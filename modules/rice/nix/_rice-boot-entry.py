import argparse
import json
import os
import sys
import tempfile

POINTER_READ_LIMIT = 256


def read_pointer(path):
    try:
        with open(path, "rb") as pointer:
            return pointer.read(POINTER_READ_LIMIT).decode("utf-8", "replace").strip()
    except OSError:
        return ""


def target_entry(theme, base_theme, specialisations):
    if theme != base_theme and theme in specialisations:
        return specialisations[theme]
    return "Default"


def split_entries(lines):
    entries = []
    current = None
    for index, line in enumerate(lines):
        if line.startswith("/"):
            slashes = len(line) - len(line.lstrip("/"))
            current = {
                "level": slashes,
                "name": line[slashes:].lstrip("+").rstrip("\n"),
                "header": index,
                "end": index + 1,
            }
            entries.append(current)
        elif line.startswith("#"):
            current = None
        elif current is not None:
            current["end"] = index + 1
    return entries


def payload(lines, entry):
    body = [
        line.rstrip("\n")
        for line in lines[entry["header"] + 1:entry["end"]]
        if not line.startswith("comment:")
    ]
    while body and not body[-1].strip():
        body.pop()
    return body


def generations(entries):
    groups = []
    for entry in entries:
        if entry["level"] == 2:
            groups.append({"directory": entry, "children": []})
        elif entry["level"] == 3 and groups:
            groups[-1]["children"].append(entry)
    return groups


def retarget(text, wanted):
    lines = text.splitlines(keepends=True)
    entries = split_entries(lines)
    top = next((e for e in entries if e["level"] == 1 and e["end"] > e["header"] + 1), None)
    if top is None:
        raise ValueError("no top-level boot entry")
    current = payload(lines, top)

    for group in generations(entries):
        children = {child["name"]: child for child in group["children"]}
        if not any(payload(lines, child) == current for child in children.values()):
            continue
        chosen = children.get(wanted) or children.get("Default")
        if chosen is None:
            raise ValueError("current generation has no Default entry")
        replacement = payload(lines, chosen)
        if replacement == current:
            return text, chosen["name"]
        kept = [line for line in lines[top["header"] + 1:top["end"]] if line.startswith("comment:")]
        new_body = kept + [line + "\n" for line in replacement]
        lines[top["header"] + 1:top["end"]] = new_body
        return "".join(lines), chosen["name"]

    raise ValueError("no generation matches the top-level boot entry")


def write_atomically(path, text):
    directory = os.path.dirname(path)
    handle, staged = tempfile.mkstemp(dir=directory, prefix=".limine.conf.")
    try:
        with os.fdopen(handle, "w") as staged_file:
            staged_file.write(text)
            staged_file.flush()
            os.fsync(staged_file.fileno())
        os.rename(staged, path)
    except BaseException:
        if os.path.exists(staged):
            os.unlink(staged)
        raise
    directory_fd = os.open(directory, os.O_RDONLY)
    try:
        os.fsync(directory_fd)
    finally:
        os.close(directory_fd)


def main():
    parser = argparse.ArgumentParser(prog="rice-boot-entry")
    parser.add_argument("--config", required=True)
    args = parser.parse_args()
    with open(args.config) as config_file:
        config = json.load(config_file)

    limine_conf = config["limineConf"]
    if not os.path.isfile(limine_conf):
        print(f"rice-boot-entry: {limine_conf} not found; nothing to do")
        return 0

    theme = read_pointer(config["pointer"]) or config["baseTheme"]
    wanted = target_entry(theme, config["baseTheme"], config["specialisations"])

    with open(limine_conf) as conf:
        text = conf.read()
    try:
        updated, chosen = retarget(text, wanted)
    except ValueError as error:
        print(f"rice-boot-entry: {error}; boot entry left unchanged", file=sys.stderr)
        return 1

    if updated == text:
        print(f"rice-boot-entry: default boot entry already '{chosen}'")
        return 0
    write_atomically(limine_conf, updated)
    print(f"rice-boot-entry: default boot entry -> '{chosen}'")
    return 0


if __name__ == "__main__":
    sys.exit(main())
