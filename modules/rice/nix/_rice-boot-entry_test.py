import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest

SOURCE = os.environ["RICE_BOOT_ENTRY_SOURCE"]
spec = importlib.util.spec_from_file_location("rice_boot_entry", SOURCE)
boot_entry = importlib.util.module_from_spec(spec)
spec.loader.exec_module(boot_entry)


def payload(system):
    return (
        "protocol: linux\n"
        f"kernel_path: boot():/limine/kernels/{system}-bzImage#abc\n"
        f"cmdline: init=/nix/store/{system}/init quiet\n"
        f"module_path: boot():/limine/kernels/{system}-initrd#def\n"
    )


def generation(number, system, expanded):
    plus = "+" if expanded else ""
    return (
        f"//{plus}Generation {number}\n"
        f"///Default\ncomment: Generation {number}, built on now\n{payload(system)}"
        f"///rice-shadow-slave\ncomment: Generation {number}, built on now\n{payload(system + '-sunless')}"
        f"///with-nvidia\ncomment: Generation {number}, built on now\n{payload(system + '-nvidia')}"
    )


CONF = (
    "timeout: 5\n"
    "default_entry: 1\n"
    "wallpaper: boot():/limine/wallpapers/hall.png\n"
    "\n# NixOS boot entries start here\n"
    f"/NixOS\ncomment: Generation 42, built on now\n{payload('sys42')}"
    "/+NixOS generations\n"
    f"{generation(42, 'sys42', True)}"
    f"{generation(41, 'sys41', False)}"
    "\n# NixOS boot entries end here\n"
)


def top_payload(text):
    lines = text.splitlines(keepends=True)
    entries = boot_entry.split_entries(lines)
    top = next(e for e in entries if e["level"] == 1 and e["end"] > e["header"] + 1)
    return "".join(line + "\n" for line in boot_entry.payload(lines, top))


class Retarget(unittest.TestCase):
    def test_points_top_entry_at_specialisation(self):
        updated, chosen = boot_entry.retarget(CONF, "rice-shadow-slave")
        self.assertEqual(chosen, "rice-shadow-slave")
        self.assertEqual(top_payload(updated), payload("sys42-sunless"))
        self.assertIn("comment: Generation 42, built on now\n" + payload("sys42-sunless") + "/+NixOS", updated)

    def test_round_trips_back_to_default(self):
        sunless, _ = boot_entry.retarget(CONF, "rice-shadow-slave")
        restored, chosen = boot_entry.retarget(sunless, "Default")
        self.assertEqual(chosen, "Default")
        self.assertEqual(restored, CONF)

    def test_is_idempotent(self):
        once, _ = boot_entry.retarget(CONF, "rice-shadow-slave")
        twice, _ = boot_entry.retarget(once, "rice-shadow-slave")
        self.assertEqual(once, twice)

    def test_unknown_entry_falls_back_to_default(self):
        updated, chosen = boot_entry.retarget(CONF, "rice-cyberpunk")
        self.assertEqual(chosen, "Default")
        self.assertEqual(updated, CONF)

    def test_refuses_when_no_generation_matches(self):
        foreign = CONF.replace(f"/NixOS\ncomment: Generation 42, built on now\n{payload('sys42')}",
                               f"/NixOS\ncomment: x\n{payload('sys99')}")
        with self.assertRaises(ValueError):
            boot_entry.retarget(foreign, "rice-shadow-slave")


class TargetEntry(unittest.TestCase):
    specs = {"shadow-slave": "rice-shadow-slave"}

    def test_mapping(self):
        self.assertEqual(boot_entry.target_entry("shadow-slave", "lotm", self.specs), "rice-shadow-slave")
        self.assertEqual(boot_entry.target_entry("lotm", "lotm", self.specs), "Default")
        self.assertEqual(boot_entry.target_entry("cyberpunk", "lotm", self.specs), "Default")
        self.assertEqual(boot_entry.target_entry("../../etc", "lotm", self.specs), "Default")


class Cli(unittest.TestCase):
    def run_cli(self, pointer_text):
        with tempfile.TemporaryDirectory() as tmp:
            conf = os.path.join(tmp, "limine.conf")
            pointer = os.path.join(tmp, "active")
            config = os.path.join(tmp, "config.json")
            with open(conf, "w") as f:
                f.write(CONF)
            if pointer_text is not None:
                with open(pointer, "w") as f:
                    f.write(pointer_text)
            with open(config, "w") as f:
                json.dump({
                    "limineConf": conf,
                    "pointer": pointer,
                    "baseTheme": "lotm",
                    "specialisations": {"shadow-slave": "rice-shadow-slave"},
                }, f)
            subprocess.run([sys.executable, SOURCE, "--config", config], check=True)
            with open(conf) as f:
                return f.read(), sorted(os.listdir(tmp))

    def test_pointer_selects_specialisation(self):
        text, files = self.run_cli("shadow-slave")
        self.assertEqual(top_payload(text), payload("sys42-sunless"))
        self.assertEqual(files, ["active", "config.json", "limine.conf"])

    def test_missing_pointer_keeps_base(self):
        text, _ = self.run_cli(None)
        self.assertEqual(text, CONF)


if __name__ == "__main__":
    unittest.main()
