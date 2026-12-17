import asyncio
import json
import os
import signal
import stat
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1]))
from server import LIMIT, NixMcp


class ServerTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.d = tempfile.TemporaryDirectory()
        self.p = Path(self.d.name)
        (self.p / "flake.nix").write_text("{}")
        source = Path(__file__).with_name("fake_nix.py")
        self.fake = self.p / "fake-nix"
        self.fake.write_text(f"#!{sys.executable}\n" + source.read_text())
        self.fake.chmod(self.fake.stat().st_mode | stat.S_IXUSR)
        self.app = NixMcp({"roots": [str(self.p)]}, str(self.fake))

    async def asyncTearDown(self):
        self.d.cleanup()

    def config(self, value):
        (self.p / ".nix-mcp-test.json").write_text(json.dumps(value))

    def records(self):
        return [json.loads(line) for line in (self.p / ".nix-mcp-invocations.jsonl").read_text().splitlines()]

    async def test_all_commands_exact_invocations_and_environment(self):
        root = str(self.p)
        cases = {
            "flake_metadata": {},
            "flake_show": {},
            "flake_check": {},
            "eval": {"attribute": "packages.x86_64-linux.nix-mcp"},
            "build": {"attributes": ["packages.x86_64-linux.nix-mcp", "checks.x86_64-linux.nix-mcp"]},
            "develop": {"devShell": "ci"},
            "run": {"app": "test", "emacsArguments": ["--batch", "--eval", "(progn (require (quote package)) (package-initialize) (require (quote merrinx-config)))", "--load", "/tmp/org-planning-validation.el", "--funcall", "ert-run-tests-batch-and-exit"]},
            "sbt": {"devShell": "ci", "tasks": ["scalafixAll", "core/test", "scalafmtAll"]},
        }
        expected = {
            "flake_metadata": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "flake", "metadata", "--json", "--no-update-lock-file", "--no-write-lock-file", root],
            "flake_show": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "flake", "show", "--json", "--no-update-lock-file", "--no-write-lock-file", root],
            "flake_check": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "flake", "check", "--keep-going", "--no-update-lock-file", "--no-write-lock-file", root],
            "eval": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "eval", "--json", "--no-update-lock-file", "--no-write-lock-file", root + "#packages.x86_64-linux.nix-mcp"],
            "build": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "build", "--json", "--no-link", "--no-update-lock-file", "--no-write-lock-file", root + "#packages.x86_64-linux.nix-mcp", root + "#checks.x86_64-linux.nix-mcp"],
            "develop": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "develop", "--no-update-lock-file", "--no-write-lock-file", root + "#ci", "--command", "true"],
            "run": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "run", "--no-update-lock-file", "--no-write-lock-file", root + "#test", "--", "--batch", "--eval", "(progn (require (quote package)) (package-initialize) (require (quote merrinx-config)))", "--load", "/tmp/org-planning-validation.el", "--funcall", "ert-run-tests-batch-and-exit"],
            "sbt": ["--option", "pure-eval", "true", "--option", "accept-flake-config", "false", "--option", "use-registries", "false", "--option", "allow-import-from-derivation", "false", "--option", "sandbox", "true", "develop", "--no-update-lock-file", "--no-write-lock-file", root + "#ci", "--command", "sbtn", "scalafixAll", "core/test", "scalafmtAll"],
        }
        for tool, extra in cases.items():
            result = await self.app.execute(tool, {"root": root, **extra})
            self.assertEqual(result["status"], "ok", tool)
            record = self.records()[-1]
            self.assertEqual(record["argv"], expected[tool])
            self.assertEqual(record["cwd"], root)
            self.assertTrue(record["stdin_eof"])
            self.assertEqual(set(record["environment"]), {"GIT_TERMINAL_PROMPT", "HOME", "LANG", "LC_ALL", "NIX_SSL_CERT_FILE", "NIX_USER_CONF_FILES", "PATH", "PYTHONNOUSERSITE", "TMPDIR", "XDG_CACHE_HOME", "XDG_CONFIG_HOME", "XDG_DATA_HOME"})
            self.assertEqual(record["environment"]["NIX_SSL_CERT_FILE"], "__CACERT__")
            self.assertFalse(Path(record["environment"]["TMPDIR"]).exists())

    async def test_run_accepts_supported_emacs_validations_only(self):
        root = str(self.p)
        base = {"root": root, "app": "test"}
        init = "(progn (require (quote package)) (package-initialize) (require (quote merrinx-config)))"
        for arguments in (
            ["--batch", "--eval", init, "--load", "/tmp/org-roam-first-use.el"],
            ["--batch", "--eval", init, "--load", "/tmp/org-planning-validation.el", "--funcall", "ert-run-tests-batch-and-exit"],
        ):
            result = await self.app.execute("run", {**base, "emacsArguments": arguments})
            self.assertEqual(result["status"], "ok")
        accepted = len(self.records())
        for arguments in (
            ["--batch", "--eval", "(delete-file \"/tmp/data\")", "--load", "/tmp/test.el"],
            ["--batch", "--load", "/tmp/test.el"],
            ["--batch", "--load", "/home/user/test.el"],
            ["--batch", "--load", "/tmp/subdir/test.el"],
            ["--batch", "--eval", init, "--load", "/tmp/other.el"],
            ["--batch", "--load", "/tmp/test.el", "--funcall", "shell-command"],
            ["--batch", "--load", "/tmp/test.el", "--eval", init],
        ):
            result = await self.app.execute("run", {**base, "emacsArguments": arguments})
            self.assertEqual(result["status"], "invalid_arguments")
        self.assertEqual((await self.app.execute("run", {**base, "app": "other", "emacsArguments": ["--batch", "--load", "/tmp/test.el"]}))["status"], "invalid_arguments")
        self.assertEqual(len(self.records()), accepted)

    async def test_null_root_and_malformed_shapes_never_spawn(self):
        invalid = [({"root": None}, "invalid_arguments"), ({"root": [], "attribute": "a"}, "unauthorized_root"), ({"root": str(self.p), "attribute": []}, "invalid_arguments"), ({"root": str(self.p), "attributes": ["a", "a"]}, "invalid_arguments"), ({"root": str(self.p), "tasks": ["clean"]}, "invalid_arguments"), ({"root": str(self.p), "tasks": ["test;bad"]}, "invalid_arguments"), ({"root": str(self.p), "devShell": "bad#shell"}, "invalid_arguments"), ({"root": str(self.p), "timeoutSeconds": 0}, "invalid_arguments"), ({"root": str(self.p), "unknown": 1}, "invalid_arguments")]
        for args, expected in invalid:
            result = await self.app.execute("eval" if "attribute" in args else "build" if "attributes" in args else "sbt" if "tasks" in args else "develop" if "devShell" in args else "flake_metadata", args)
            self.assertEqual(result["status"], expected)
        self.assertFalse((self.p / ".nix-mcp-invocations.jsonl").exists())

    async def test_output_status_matrix(self):
        for mode, expected in (("json", "ok"), ("text", "invalid_output"), ("invalid-utf8", "invalid_output"), ("invalid-json-utf8", "invalid_output"), ("stdout-flood", "truncated"), ("stderr-flood", "truncated"), ("both-flood", "truncated"), ("nonzero", "execution_error"), ("partial", "invalid_output")):
            self.config({"mode": mode, "code": 9 if mode == "nonzero" else 0})
            result = await self.app.execute("flake_metadata", {"root": str(self.p), "timeoutSeconds": 1})
            self.assertEqual(result["status"], expected, mode)
            self.assertLessEqual(result["stdout"]["capturedBytes"], LIMIT)
            self.assertLessEqual(result["stderr"]["capturedBytes"], LIMIT)
            self.assertEqual(result["status"] == "ok", result["error"] is None)
        self.config({"mode": "invalid-json-utf8"})
        result = await self.app.execute("flake_metadata", {"root": str(self.p)})
        self.assertFalse(result["jsonParsed"])
        self.assertIsNone(result["data"])
        self.assertTrue(result["error"])
        self.assertTrue(result["status"] != "ok")
        self.assertFalse(result["stdout"]["encodingValid"])
        self.assertTrue(result["stdout"]["text"])
        self.config({"mode": "wait"})
        result = await self.app.execute("flake_metadata", {"root": str(self.p), "timeoutSeconds": 1})
        self.assertEqual(result["status"], "timeout")

    async def test_busy_cancellation_and_reuse(self):
        self.config({"mode": "wait"})
        first = asyncio.create_task(self.app.execute("flake_metadata", {"root": str(self.p), "timeoutSeconds": 10}))
        await asyncio.sleep(.1)
        busy = await self.app.execute("flake_show", {"root": str(self.p)})
        self.assertEqual(busy["status"], "busy")
        first.cancel()
        with self.assertRaises(asyncio.CancelledError):
            await first
        self.config({"mode": "json"})
        self.assertEqual((await self.app.execute("flake_metadata", {"root": str(self.p) }))[
            "status"], "ok")

    async def test_parent_exits_first_and_term_resistant_descendants_are_cleaned(self):
        for mode in ("term-resistant", "parent-exits"):
            self.config({"mode": mode})
            result = await self.app.execute("flake_metadata", {"root": str(self.p), "timeoutSeconds": 1})
            self.assertEqual(result["status"], "timeout" if mode == "term-resistant" else "invalid_output")
            marker = self.p / ".nix-mcp-descendant"
            if marker.exists():
                pid = int(marker.read_text())
                with self.assertRaises(ProcessLookupError):
                    os.kill(pid, 0)
                marker.unlink()
            self.assertFalse(marker.exists())
        self.config({"mode": "json"})
        self.assertEqual((await self.app.execute("flake_metadata", {"root": str(self.p)}))["status"], "ok")

    def test_validation_and_schema(self):
        schema = self.app.schema("build")
        self.assertFalse(schema["additionalProperties"])
        self.assertEqual(self.app.validate("eval", {"attribute": "a", "timeoutSeconds": True})[2], "invalid_arguments")
        self.assertEqual(self.app.validate("eval", {"root": str(self.p), "attribute": "a", "timeoutSeconds": 1800})[2], None)
        self.assertEqual(self.app.validate("eval", {"root": str(self.p), "attribute": "a", "timeoutSeconds": 1801})[2], "invalid_arguments")
        self.assertEqual(self.app.validate("build", {"attributes": ["a", "a"]})[2], "invalid_arguments")
        self.assertEqual(self.app.validate("eval", {"attribute": "a;bad"})[2], "invalid_arguments")
        self.assertEqual(self.app.validate("sbt", {"root": str(self.p), "tasks": ["compile", "testQuick", "scalafixAll --check", "core/scalafmtCheckAll"]})[2], None)
        self.assertEqual(self.app.validate("sbt", {"root": str(self.p), "tasks": ["clean"]})[2], "invalid_arguments")


if __name__ == "__main__":
    unittest.main()
