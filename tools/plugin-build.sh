#!/bin/sh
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
# plugin-build.sh, copies the plugin into Beebium's tree and builds it
# version 2.3.2, 19 December 2026.

# Copies acorn-aes-coprocessor/ one way into Beebium's tree and builds it there, leaving Beebium's
# bundled ROM in place (tools/paths.sh, copy_plugin). Beebium v0.23.0 and later build the plugin
# themselves, so its CMake files are never edited. Use: tools/plugin-build.sh   Paths: tools/paths.sh.
# AES_PLUGIN_SRC names another source folder, for a run against an empty stub.

set -e
here="$(cd "$(dirname "$0")" && pwd)"
AES_SOURCE="$(cd "$here/.." && pwd)"
. "$here/paths.sh"
need_beebium
# A tree that built AESulator 1.0.0 still has the plugin under its old name, which defines the same
# targets, so the build would fail with a message about duplicate targets (review, 21 Nov 2026).
if [ -d "$BEEBIUM_DIR/src/extensions/aes-coprocessor" ]; then
    echo "This Beebium folder still holds AESulator 1.0.0's plugin (src/extensions/aes-coprocessor)." >&2
    echo "Use a fresh clone of Beebium's latest release, as BUILDING.md says, and point BEEBIUM_DIR at it." >&2
    exit 1
fi
if ! grep -q 'add_subdirectory(acorn-aes-coprocessor)' "$BEEBIUM_DIR/src/extensions/CMakeLists.txt"; then
    echo "This Beebium does not build the AES plugin itself: it needs v0.23.0 or later." >&2
    exit 1
fi
# A clone of Beebium: its copy of the plugin as released, for the tripwire's drift check, taken
# from git before ours is copied over it (tools/beebium-build.sh --copy-from keeps one otherwise).
if [ -d "$BEEBIUM_DIR/.git" ]; then
    release="$AES_SCRATCH/beebium-release"
    rm -rf "$release"
    mkdir -p "$release/plugin" "$release/python-tests"
    git -C "$BEEBIUM_DIR" archive HEAD src/extensions/acorn-aes-coprocessor | tar -x -C "$release/plugin" --strip-components=3
    git -C "$BEEBIUM_DIR" archive HEAD clients/beebium-python-client/tests/aes | tar -x -C "$release/python-tests" --strip-components=4
fi
copy_plugin
exec "$here/beebium-build.sh"
