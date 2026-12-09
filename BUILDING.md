# Building AESulator

AESulator is a plugin for Beebium, the BBC Micro emulator. It is built inside a copy of Beebium's source, version v0.24.1 (commit `cd1cdf6`), and is tested with that version only. Beebium has carried its own copy of AESulator since v0.23.0; step 6 puts this package's copy in its place. AESulator 2.3.0 has been built and tested on an Apple silicon Mac (macOS 27.2). Compiling AESulator under Linux hasn't been tested.

## 1. Get Beebium

Clone Beebium and check out v0.24.1. At that version Beebium has no submodules. Use a fresh clone, not a Beebium folder that built AESulator 1.0.0: that folder still holds the old plugin, `aes-coprocessor`, and step 6 stops if it finds it.

```
git clone https://github.com/rob-smallshire/beebium.git
git -C beebium checkout v0.24.1
```

## 2. Get a ROM

AESulator needs the AES's Executive ROM, a 16 KB image. This package does not include one. Beebium v0.24.1 does: its copy of the plugin holds `roms/acorn-aes-executive_1_00.rom` (SHA-1 starting `f86bbc48`, the image the tests are built on), step 6 keeps it, and the server uses it when you give no ROM of your own. To use another image, or to run the tests tied to a ROM, name a ROM file in `AES_ROM` (step 4); Beebium's own copy will do, at `src/extensions/acorn-aes-coprocessor/roms/` in Beebium's folder. Where to look for other images: "Where to find things" in `docs/user-guide.md`.

## 3. The folders

Three things, each wherever you like:

```
beebium/              Beebium's source, v0.24.1: BEEBIUM_DIR
    build/            made in step 6: Beebium's build, the servers, the test environment
AESulator/            this package, the folder holding this file
    acorn-aes-coprocessor/  the plugin
    tools/            the build scripts
    aes-paths.sh      your paths, if you use the file (step 4)
a ROM file           the Executive ROM, for the tests (step 2): AES_ROM
```

## 4. Say where things are

Either set the two paths in the terminal, each time you open a terminal:

```
export BEEBIUM_DIR="/path/to/beebium"
export AES_ROM="/path/to/your/rom"
```

Or write them once in a file. Copy the template, then open `aes-paths.sh` and follow the instructions inside it. The scripts read `aes-paths.sh` themselves. In this package's folder:

```
cp aes-paths.template.sh aes-paths.sh
```

A path set with `export` is used ahead of the one in the file, and so is `CMAKE_PREFIX_PATH` (step 5).

## 5. Install Beebium's prerequisites

Install what Beebium's own guide lists as prerequisites: [docs/building.md at v0.24.1](https://github.com/rob-smallshire/beebium/blob/v0.24.1/docs/building.md). Skip its build commands: step 6 does the one build, and a second build made another way can clash with it.

Also install [uv](https://docs.astral.sh/uv/getting-started/installation/), which the server tests in step 7 need. With Homebrew: `brew install uv`.

Beebium's list includes Xcode 16 and XcodeGen, which we took to be for its Mac app. Our own builds of the server, which is all this builds, used Xcode's Command Line Tools alone, without full Xcode.

If your libraries are not where Homebrew puts them, set `CMAKE_PREFIX_PATH` to their folder before step 6: with `export` in the terminal, or as a line `CMAKE_PREFIX_PATH="/path/to/them"` in `aes-paths.sh`.

## 6. Add the plugin and build

From this package's folder:

```
tools/plugin-build.sh
```

It copies `acorn-aes-coprocessor/` into Beebium's tree over Beebium's own copy, `src/extensions/acorn-aes-coprocessor/`, keeping Beebium's `roms/` folder there and the ROM entries in its `manifest.json`. Beebium's build files already build the plugin, so they are not changed. Then it builds Beebium's servers with the plugin. It writes nothing outside Beebium's folder, and it stops if the Beebium there is older than v0.23.0.

A fresh build took about 10 minutes on the Intel Mac and about 3 minutes on the Apple silicon Mac. The script compiles 4 files at a time unless `AES_BUILD_JOBS` says otherwise. It uses Ninja if Ninja is installed, and CMake's default otherwise.

## 7. Test

From this package's folder, first the plugin's own tests:

```
acorn-aes-coprocessor/tests/run-tests.sh
```

They take about a minute and print almost nothing until a summary line. With the tested ROM (SHA-1 starting `f86bbc48`) it is `282 tests, 0 failed, 0 skipped`. A ROM with no facts file skips the tests that need one, and each `SKIPPED` line says why.

Then the tests in the built server:

```
acorn-aes-coprocessor/tests/run-server-tests.sh
```

These need [uv](https://docs.astral.sh/uv/getting-started/installation/), which fetches the right Python and the test packages itself. uv keeps its downloaded Python and its cache in your home folder, and the test environment in Beebium's build folder. With the tested ROM they take about 8 minutes, because the tests tied to the ROM run too, and end `105 passed, 17 skipped`. Each skip says why: 14 check the project's own packaging, which is not in this package; 1 needs a test disc that is not in this package; and 2 check how the server picks its ROM, and each applies only when no ROM is named or a different one is. With a ROM that has no facts file they take about a minute.

## 8. Run

```
$BEEBIUM_DIR/build/src/server/beebium-model-b --fdc acorn-1770 --sideways "slot=14:type=rom:image=acorn-dfs_2_26.rom" --tube-aes
```

That uses the ROM Beebium includes (step 2). To use your own, put it after `--tube-aes`, in quotes: `--tube-aes "rom=$AES_ROM"`.

`$BEEBIUM_DIR` and `$AES_ROM` exist only in a terminal where you set them. If you use `aes-paths.sh` (step 4), load it into this terminal first, from this package's folder:

```
. ./aes-paths.sh
```

If you set `BEEBIUM_BUILD`, the server is in `$BEEBIUM_BUILD/src/server/` instead of `$BEEBIUM_DIR/build/src/server/`. Or use this form, from Beebium's folder, with your own full paths:

```
cd /path/to/beebium
build/src/server/beebium-model-b --fdc acorn-1770 --sideways "slot=14:type=rom:image=acorn-dfs_2_26.rom" --tube-aes "rom=/path/to/your/rom"
```

The screen (step 9) shows `ARM Second Processor 4096K` (some ROM versions begin it with `Acorn `), `Acorn 1770 DFS` and `BASIC`, then the `A*` prompt.

With your own ROM, keep the quotes and put its path after `rom=`. The other settings and a fuller example are in `docs/user-guide.md`. Beebium's server is one program, `beebium-server`, with a name beside it for each model (`beebium-model-b`, `beebium-master-128` and the others), each a link to it. Each model offers `--tube-aes`; the tests use `beebium-model-b`.

The server keeps running; leave this terminal open while you do step 9. To stop it, press Ctrl+C in this terminal, as Beebium's [command-line guide](https://github.com/rob-smallshire/beebium/blob/v0.24.1/docs/cli.md) says.

## 9. See the screen

The server has no window of its own. To see the BBC Micro's screen, start Beebium's macOS app (how to get it: [Beebium's README at v0.24.1](https://github.com/rob-smallshire/beebium/blob/v0.24.1/README.md)), choose File > Connect…, and press Connect. The address it offers is the server's own default.

## If it goes wrong

- "Permission denied" when you start a script: the scripts have lost their executable mark on the way. From this package's folder, run `chmod +x tools/*.sh acorn-aes-coprocessor/tests/*.sh`.
- "BEEBIUM_DIR is not set": set it, as in step 4.
- "No Beebium at BEEBIUM_DIR": the folder has moved or was never made. Check the path.
- "The plugin is not in Beebium's tree": run step 6 before the server tests.
- "This Beebium folder still holds AESulator 1.0.0's plugin": use a fresh clone of Beebium, as in step 1, and point `BEEBIUM_DIR` at it.
- "uv: command not found", or "The server tests need uv": install uv, as in step 5.
- The tests seem to hang: they print nothing while they run. Give them the times in step 7.
- Many `SKIPPED` lines: `AES_ROM` is unset, or your ROM has no facts file in `acorn-aes-coprocessor/tests/rom-facts/`.
- Beebium itself will not build: see the troubleshooting section of its guide.
