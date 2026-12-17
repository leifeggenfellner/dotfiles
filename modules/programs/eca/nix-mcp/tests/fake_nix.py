import json
import os
import signal
import subprocess
import sys
import time
from pathlib import Path


def load_config(root):
    path = Path(root) / ".nix-mcp-test.json"
    if not path.is_file():
        return {}
    return json.loads(path.read_text(encoding="utf-8"))


def record(root, argv, stdin_eof):
    path = Path(root) / ".nix-mcp-invocations.jsonl"
    item = {"argv": argv, "cwd": os.getcwd(), "environment": dict(sorted(os.environ.items())),
            "stdin_eof": stdin_eof, "pid": os.getpid(), "pgid": os.getpgid(0)}
    with path.open("a", encoding="utf-8") as stream:
        stream.write(json.dumps(item, sort_keys=True) + "\n")


def main():
    root = os.getcwd()
    config = load_config(root)
    mode = config.get("mode", "json")
    argv = sys.argv[1:]
    record(root, argv, True)
    if mode == "wait":
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        time.sleep(float(config.get("seconds", 120)))
    elif mode == "term-resistant":
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        child = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(120)"])
        (Path(root) / ".nix-mcp-descendant").write_text(str(child.pid))
        time.sleep(120)
    elif mode == "parent-exits":
        child = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(120)"])
        (Path(root) / ".nix-mcp-descendant").write_text(str(child.pid))
        return 0
    elif mode == "invalid-utf8":
        sys.stdout.buffer.write(b"\xff\xfe")
        return 0
    elif mode == "invalid-json-utf8":
        sys.stdout.buffer.write(b'{"value":"\xff"}')
        return 0
    elif mode == "text":
        print("not json")
        return 0
    elif mode == "nonzero":
        print("failure", file=sys.stderr)
        return int(config.get("code", 17))
    elif mode in {"stdout-flood", "stderr-flood", "both-flood"}:
        if mode in {"stdout-flood", "both-flood"}:
            sys.stdout.write("x" * 100000)
        if mode in {"stderr-flood", "both-flood"}:
            sys.stderr.write("y" * 100000)
        return int(config.get("code", 0))
    elif mode == "partial":
        sys.stdout.write('{"partial":')
        return 0
    else:
        json.dump(config.get("result", {"ok": True}), sys.stdout, separators=(",", ":"))
        sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
