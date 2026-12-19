#!/usr/bin/env python3
# Copyright 2026 James Sargent <acheton1984@letterboxes.org>
#
# This file is part of AESulator, a plugin for Beebium.
#
# AESulator is free software: you can redistribute it and/or modify it under the terms of the
# GNU General Public License as published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version. AESulator is distributed in the hope that it will
# be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
# FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
# You should have received a copy of the GNU General Public License along with AESulator.
# If not, see <https://www.gnu.org/licenses/>.

# AESulator: the Acorn ARM Evaluation System, a Beebium plugin.
# beebium-tree.py, our plugin folder beside Beebium's copy of it: the manifest, the tree check, the drift
# version 2.3.2, 19 December 2026.

"""Beebium bundles the Executive ROM with its copy of the plugin; AESulator ships none. So when our
folder is copied into Beebium's tree, Beebium's roms/ folder, its manifest's "roms" block and its
"rom" setting stay Beebium's, and everything else is ours.

Use:
  beebium-tree.py manifest <our folder> <tree folder>
      Writes the tree's manifest.json: ours, with the tree's "roms" block and "rom" setting kept, if it
      has them. Run after the rest of the folder is copied (tools/paths.sh, copy_plugin).
  beebium-tree.py check <our folder> <tree folder>
      The tree copy against ours, read only: the same files, byte for byte, apart from roms/ and those
      two parts of the manifest. Prints "tree copy matches repo: yes" or the differences; exits 1 if any.
  beebium-tree.py drift <our folder> <Beebium's released copy>
      Beebium's copy as released (plugin/ and python-tests/, kept by tools/beebium-build.sh --copy-from)
      against ours, ignoring the deliberate differences (OURS_ONLY below, and Beebium's ROM) and each
      file's version line. A report: always exits 0.
"""
import difflib
import filecmp
import json
import re
import sys
from pathlib import Path

IGNORED = {"__pycache__", ".DS_Store"}
ROM_KEYS = ("bundled", "default", "required", "description")
# Ours alone, on purpose: our tooling, the tests that need our own
# discs, and the ROM facts file held back from every published copy.
OURS_ONLY = {"README.md", "tests/run-tests.sh", "tests/test-env.sh", "tests/run-milestone.sh",
             "tests/run-server-tests.sh", "tests/milestone.cpp", "tests/pyproject.toml", "tests/uv.lock",
             "tests/test_portability.py",
             "tests/rom-facts/abcc71cbc43489e89a87aac64e67b17daef5895a.txt"}
VERSION_LINE = re.compile(r"^(//|#) version \d+\.\d+\.\d+, .*$", re.M)


def block(text, start, end_indent):
    """The lines from the one starting with `start` to the first line that is `end_indent` plus a
    closing bracket, inclusive; None if there is no such start."""
    lines = text.split("\n")
    for i, line in enumerate(lines):
        if line.startswith(start):
            for j in range(i + 1, len(lines)):
                if re.fullmatch(end_indent + r"[\]}],?", lines[j]):
                    return "\n".join(lines[i:j + 1])
    return None


def rom_setting(text):
    """The "rom" setting's object in a manifest's text, from its opening brace to its closing one."""
    found = re.search(r'\n(        \{\n            "key": "rom",\n.*?\n        \},?)\n', text, re.S)
    return found.group(1) if found else None


def merged(ours, tree):
    """Our manifest's text with the tree's "roms" block and "rom" setting, if the tree has them."""
    roms = block(tree, '    "roms": [', "    ")
    if roms is None:
        return ours
    ours_rom, tree_rom = rom_setting(ours), rom_setting(tree)
    if ours_rom is None or tree_rom is None:
        sys.exit("beebium-tree.py: a manifest has no \"rom\" setting where one is expected")
    text = ours.replace(ours_rom, tree_rom.rstrip(",") + ("," if ours_rom.endswith(",") else ""), 1)
    text = text.replace('    "parameters": [', roms + "\n" + '    "parameters": [', 1)
    # Only those two parts differ from ours.
    a, b = json.loads(ours), json.loads(text)
    b.pop("roms")
    rom_a = next(p for p in a["parameters"] if p["key"] == "rom")
    rom_b = next(p for p in b["parameters"] if p["key"] == "rom")
    for key in ROM_KEYS:
        rom_a.pop(key, None)
        rom_b.pop(key, None)
    assert a == b, "the merged manifest differs from ours outside the ROM's parts"
    return text


def files(folder):
    return {str(p.relative_to(folder)) for p in folder.rglob("*")
            if p.is_file() and not IGNORED & set(p.parts)}


def manifest(ours, tree):
    want = merged((ours / "manifest.json").read_text(), (tree / "manifest.json").read_text())
    path = tree / "manifest.json"
    if path.read_text() != want:
        path.write_text(want)


def check(ours, tree):
    ours_files = files(ours)
    tree_files = {f for f in files(tree) if not f.startswith("roms/")}
    problems = [f"only in the repo: {f}" for f in sorted(ours_files - tree_files)]
    problems += [f"only in Beebium's tree: {f}" for f in sorted(tree_files - ours_files)]
    for f in sorted(ours_files & tree_files - {"manifest.json"}):
        if not filecmp.cmp(ours / f, tree / f, shallow=False):
            problems.append(f"differs: {f}")
    tree_manifest = (tree / "manifest.json").read_text()
    if merged((ours / "manifest.json").read_text(), tree_manifest) != tree_manifest:
        problems.append("differs: manifest.json, beyond Beebium's ROM")
    if problems:
        print("tree copy matches repo: no")
        print("\n".join(problems[:10]))
        return 1
    print("tree copy matches repo: yes")
    return 0


def drift(ours, release):
    """Our folder mapped onto Beebium's: the plugin onto plugin/, our Python tests onto python-tests/."""
    plugin, python = release / "plugin", release / "python-tests"
    if not plugin.is_dir():
        print(f"drift: no copy of Beebium's released plugin at {release} (made by tools/beebium-build.sh --copy-from)")
        return 0
    pairs = {}
    for f in files(ours):
        if f in OURS_ONLY:
            continue
        name = Path(f).name
        if f.startswith("tests/") and name.endswith(".py") and "/" not in f[6:]:
            pairs[f] = python / name
        else:
            pairs[f] = plugin / f
    theirs = {f"(Beebium) {f}" for f in files(plugin) if not f.startswith("roms/") and not (ours / f).exists()}
    theirs |= {f"(Beebium) python-tests/{f}" for f in files(python) if not (ours / "tests" / f).exists()} \
        if python.is_dir() else set()
    differ, only_ours = [], []
    for f, other in sorted(pairs.items()):
        if not other.is_file():
            only_ours.append(f)
            continue
        a, b = (ours / f).read_text(errors="replace"), other.read_text(errors="replace")
        if f == "manifest.json":
            a = merged(a, b)
            a, b = re.sub(r'"version": "[^"]*"', '"version"', a), re.sub(r'"version": "[^"]*"', '"version"', b)
        a, b = VERSION_LINE.sub("", a), VERSION_LINE.sub("", b)
        if a != b:
            changed = sum(1 for line in difflib.unified_diff(a.split("\n"), b.split("\n"), lineterm="", n=0)
                          if line[:1] in "+-" and not line.startswith(("+++", "---")))
            differ.append(f"{f} ({changed} lines)")
    if not (differ or only_ours or theirs):
        print("drift from Beebium's release: none beyond the deliberate differences")
        return 0
    print(f"drift from Beebium's release: {len(differ)} file(s) differ, {len(only_ours)} ours only, "
          f"{len(theirs)} Beebium's only (deliberate differences and version lines ignored)")
    for line in differ:
        print(f"  differs: {line}")
    for line in only_ours:
        print(f"  ours only: {line}")
    for line in sorted(theirs):
        print(f"  Beebium's only: {line}")
    return 0


def main():
    if len(sys.argv) != 4 or sys.argv[1] not in ("manifest", "check", "drift"):
        sys.exit(__doc__)
    ours, other = Path(sys.argv[2]), Path(sys.argv[3])
    if sys.argv[1] == "manifest":
        manifest(ours, other)
        return 0
    return check(ours, other) if sys.argv[1] == "check" else drift(ours, other)


sys.exit(main())
