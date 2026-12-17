import asyncio
import json
import os
import shutil
import tempfile
import unittest
from pathlib import Path


class JsonRpcClient:
    def __init__(self, process):
        self.process = process
        self.ident = 0

    async def request(self, method, params=None):
        self.ident += 1
        ident = self.ident
        line = {"jsonrpc": "2.0", "id": ident, "method": method}
        if params is not None:
            line["params"] = params
        self.process.stdin.write((json.dumps(line, separators=(",", ":")) + "\n").encode())
        await self.process.stdin.drain()
        while True:
            raw = await asyncio.wait_for(self.process.stdout.readline(), 30)
            self.assert_line(raw)
            message = json.loads(raw)
            if message.get("id") == ident:
                return message

    async def notification(self, method, params=None):
        line = {"jsonrpc": "2.0", "method": method}
        if params is not None:
            line["params"] = params
        await self.notification_raw(line)

    async def notification_raw(self, line):
        self.process.stdin.write((json.dumps(line, separators=(",", ":")) + "\n").encode())
        await self.process.stdin.drain()

    @staticmethod
    def assert_line(raw):
        if not raw:
            raise AssertionError("server closed stdout")
        if len(raw) > 2 * 1024 * 1024:
            raise AssertionError("oversized protocol line")


class ProtocolTests(unittest.IsolatedAsyncioTestCase):
    async def launch(self, production=False):
        root = Path(tempfile.mkdtemp(prefix="nix-mcp-protocol-"))
        (root / "flake.nix").write_text("{}")
        config = root / "config.json"
        config.write_text(json.dumps({"roots": [str(root)]}, separators=(",", ":")))
        executable = os.environ["NIX_MCP_PRODUCTION_SERVER" if production else "NIX_MCP_TEST_SERVER"]
        process = await asyncio.create_subprocess_exec(
            executable, "--config", str(config), stdin=asyncio.subprocess.PIPE,
            stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE,
            limit=2 * 1024 * 1024)
        return root, process, JsonRpcClient(process)

    async def finish(self, root, process):
        if process.stdin and not process.stdin.is_closing():
            process.stdin.close()
        natural_error = None
        try:
            await asyncio.wait_for(process.wait(), 2)
        except asyncio.TimeoutError as error:
            natural_error = error
        finally:
            if natural_error is not None:
                process.terminate()
                try:
                    await asyncio.wait_for(process.wait(), 2)
                except asyncio.TimeoutError:
                    process.kill()
                    await asyncio.wait_for(process.wait(), 2)
        stderr = await asyncio.wait_for(process.stderr.read(4097), 1)
        self.assertLessEqual(len(stderr), 4096)
        if natural_error is not None:
            self.fail("server did not exit naturally after stdin EOF")
        self.assertIsNotNone(process.returncode)
        marker = root / ".nix-mcp-descendant"
        if marker.exists():
            pid = int(marker.read_text())
            with self.assertRaises(ProcessLookupError):
                os.kill(pid, 0)
        shutil.rmtree(root)

    async def test_installed_server_protocol_and_cancellation(self):
        root, process, client = await self.launch()
        try:
            initialized = await client.request("initialize", {"protocolVersion": "2025-11-25", "capabilities": {}, "clientInfo": {"name": "test", "version": "1"}})
            self.assertEqual(initialized["result"]["protocolVersion"], "2025-11-25")
            await client.notification("notifications/initialized")
            self.assertIn("result", await client.request("ping"))
            listed = (await client.request("tools/list"))["result"]["tools"]
            self.assertEqual({tool["name"] for tool in listed}, {"flake_metadata", "flake_show", "flake_check", "eval", "build", "develop", "run", "sbt"})
            for tool in listed:
                self.assertEqual(tool["inputSchema"]["type"], "object")
                self.assertIn("root", tool["inputSchema"]["properties"])
                self.assertFalse(tool["inputSchema"]["additionalProperties"])
            good = await client.request("tools/call", {"name": "flake_metadata", "arguments": {"root": str(root)}})
            content = json.loads(good["result"]["content"][0]["text"])
            self.assertEqual(content["schemaVersion"], 1)
            self.assertFalse(good["result"]["isError"])
            (root / ".nix-mcp-test.json").write_text(json.dumps({"mode": "invalid-json-utf8"}))
            malformed = await client.request("tools/call", {"name": "flake_metadata", "arguments": {"root": str(root)}})
            malformed_content = json.loads(malformed["result"]["content"][0]["text"])
            self.assertEqual(malformed_content["status"], "invalid_output")
            self.assertFalse(malformed_content["jsonParsed"])
            self.assertIsNone(malformed_content["data"])
            self.assertTrue(malformed["result"]["isError"])
            bad = await client.request("tools/call", {"name": "eval", "arguments": {"root": str(root), "attribute": "bad;input"}})
            self.assertTrue(bad["result"]["isError"])
            self.assertEqual(json.loads(bad["result"]["content"][0]["text"])["status"], "invalid_arguments")
            (root / ".nix-mcp-test.json").write_text(json.dumps({"mode": "wait"}))
            client.ident += 1
            request_id = client.ident
            await client.notification_raw({"jsonrpc": "2.0", "id": request_id, "method": "tools/call", "params": {"name": "flake_metadata", "arguments": {"root": str(root)}}})
            await asyncio.sleep(.2)
            await client.notification("notifications/cancelled", {"requestId": request_id})
            # MCP: a cancelled request is never answered, so the next line must be the ping reply.
            client.ident += 1
            await client.notification_raw({"jsonrpc": "2.0", "id": client.ident, "method": "ping"})
            raw = await asyncio.wait_for(process.stdout.readline(), 5)
            client.assert_line(raw)
            pong = json.loads(raw)
            self.assertEqual(pong["id"], client.ident)
            self.assertIn("result", pong)
        finally:
            await self.finish(root, process)

    async def test_active_eof_exits(self):
        root, process, client = await self.launch()
        try:
            await client.request("initialize", {"protocolVersion": "2025-11-25", "capabilities": {}, "clientInfo": {"name": "test", "version": "1"}})
            await client.notification("notifications/initialized")
        finally:
            await self.finish(root, process)

    async def test_production_initialize_list_ping_invalid_and_eof(self):
        root, process, client = await self.launch(production=True)
        try:
            await client.request("initialize", {"protocolVersion": "2025-11-25", "capabilities": {}, "clientInfo": {"name": "test", "version": "1"}})
            await client.notification("notifications/initialized")
            self.assertIn("tools", (await client.request("tools/list"))["result"])
            self.assertIn("result", await client.request("ping"))
            bad = await client.request("tools/call", {"name": "eval", "arguments": {"root": str(root), "attribute": "bad;input"}})
            self.assertTrue(bad["result"]["isError"])
        finally:
            await self.finish(root, process)


if __name__ == "__main__":
    unittest.main()
