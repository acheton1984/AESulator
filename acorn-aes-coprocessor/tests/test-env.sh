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
# test-env.sh, sets up what the Python tests read
# version 2.3.2, 19 December 2026.

# Sourced by run-server-tests.sh and tools/run-py.sh, which set `here` to this folder first.
# Puts the current acorn-aes-coprocessor/ in Beebium's tree, one way, and sets what the Python tests read.

AES_SOURCE="$(cd "$here/../.." && pwd)"
. "$AES_SOURCE/tools/paths.sh"
need_beebium
tree="$BEEBIUM_DIR/src/extensions/acorn-aes-coprocessor"
if [ ! -d "$tree" ]; then
    echo "The plugin is not in Beebium's tree: run tools/plugin-build.sh first." >&2
    exit 1
fi
copy_plugin
if [ -f "$AES_ROM" ]; then echo "$(shasum <"$AES_ROM" | cut -c1-40)  \$AES_ROM (path not shown)"; fi
export AES_SOURCE
export AES_TUBE_LOG_DIR="$BEEBIUM_BUILD/src/extensions/acorn-aes-coprocessor/tube-log"
python_env
