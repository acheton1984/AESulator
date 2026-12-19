# The test pack: the real AES and AESulator, side by side

This pack lets you check AESulator against a real ARM Evaluation System. It holds the test programs we ran on a real AES, what that board printed, and what AESulator 2.3.1 prints for the same programs. AESulator 2.3.2 changes only documents, so it prints the same. This guide says how to read them. You don't need to read code.

What the board's results mean for the ARM1 and the AES is in the design document, [The ARM1 and the AES](arm1-and-aes.md). This guide links to it rather than repeating it.

## What is in the pack

The pack is the folder `test-pack/` at the top of the package.
- **`discs/`**: the test discs, as disc images for a BBC Micro's disc drive. Each holds our own test programs and the small files that run them. A `-keys.txt` file beside a disc lists its function keys.
- **`tests/`**: one folder for each test program, named after it, for example `T02TIME`. Each folder holds:
  - the program's source, `T02TIME.s`. Its header says what the test asks and, where it was written down, what each possible answer would mean. It was written before the board ran it.
  - `board-<date>-<log>.txt`: what the real AES printed.
  - `aesulator-<disc>-<log>.txt`: what AESulator 2.3.1 printed for the same program.
- **`timing-results.md`**: every timing figure, the board's beside each AESulator release's.

The two logs in a folder are made to be read line by line, side by side.

The test sources and `timing-results.md` also cite the project's private notes (`HARDWARE.md`, files under `results/`, `notes/` and `tests/`, and step and phase numbers). Those notes are not in this package; the design document is the published home of the same facts.

## Whose runs

We are very grateful to Ian Smallshire, who let us run the first batch of tests on his AES and then ran the follow-up tests himself.

That one real AES, with 4 MB of memory and a BBC Master 128 as its host, was tested four times:

| Date | Discs | Run by | Logs in the pack |
|---|---|---|---|
| 15 November 2026 | AESTESTS, AESTIER2, AESTIER3, AESTIER4 | AESulator's author | Yes |
| 2 December 2026 | AESTIER8 | Ian Smallshire, the board's owner, for us | Yes |
| 3 December 2026 | AESTIER9 | Ian Smallshire, for us | Yes |
| 3 December 2026, the memory card out (2 MB) | AESTIER10 | Ian Smallshire, for us | Yes |

The board's logs from all four runs are in the pack, each beside AESulator's log for the same program. What they mean is in the design document, [Part 3 (b)](arm1-and-aes.md#b-the-real-aes-testing).

## How the logs were made

Each log is what a program wrote to the disc, with only its line endings changed. The board's are as the board wrote them. The host's own messages, which show its set-up, are left out: its list of ROMs and the Executive's version report. On 2 December one file held seven tests; the pack has it cut into one file per test, at each test's first line.

AESulator's logs come from AESulator 2.3.1 in Beebium 0.25.3, on an emulated BBC Model B, with the board's own Executive ROM, run as each disc's instructions say. The board's ROM is not in the pack, because Acorn's software isn't ours to give.

## Reading a log

Every program prints the same kind of lines:
- `START` and `Finished after`: the host's clock when the program started and how long it took. They differ on every run, so they are never compared.
- `CMD`, `ADDR` and `EXPECT`: what ran, where it sat in memory, and how long it should take.
- One line per result, with its values in hexadecimal (`&` means hex).
- `DONE` at the end. A program that stopped the board has no `DONE` line, only the Executive's message.

Timing tests run each loop three times, as rounds `R1`, `R2` and `R3`. In each loop's line, `d` is its time in centiseconds, in hex, `p` the time predicted from Acorn's documents, and `t0` and `t1` the clock at its start and end.

## Timings: one centisecond either way

A timing that is one centisecond (cs) off the board's counts as the same. The programs read the host's clock, which counts in centiseconds, and a run can start anywhere within one of them. So the same work can read one more or one less.

In practice, AESulator's plain loops read 104 cs where the board's read 105. The board is a little slower than its documents, by about 0.1%, in every plain loop. AESulator keeps to the documents' cycle counts and is not tuned to match so small a difference.

## The evidence labels

The sources mark each claim about the real hardware with a label:
- **DOC**: from a document, named, such as Acorn's ARM Software Reference Manual (SW) or Hardware Reference Manual (HW). The design document's [Part 4](arm1-and-aes.md#part-4-sources) lists them.
- **SRC**: from source code or a ROM, such as the Executive's own source.
- **INF**: inferred, worked out from the documents or from other results.
- **USER**: from our own knowledge or a measurement we made, such as the board's results.
- **UNK**: not known.

The design document uses three plainer labels in its tables, Doc, Board and Reasoning, and explains them in [Part 1](arm1-and-aes.md#part-1-the-reference). AESulator's own output is never evidence about a real board: it shows what AESulator does.

## The tests

"Before the run" says whether the source's header gives the possible answers and AESulator's prediction, written before the board ran it. "AESulator 2.3.1" compares its log with the board's, clock lines aside. Each folder holds the source and both logs.

### 15 November 2026

| Test | What it asks | Before the run | AESulator 2.3.1 against the board | What the board showed |
|---|---|---|---|---|
| [T01ROM](../test-pack/tests/T01ROM/), test 1 | The board's ROM: its checksums | Yes | The same, with the board's ROM | Not the ROM Beebium includes: its sums differ |
| [T02TIME](../test-pack/tests/T02TIME/), test 2 | What each kind of instruction costs | Yes | The same; plain loops 1 cs faster | [B11](arm1-and-aes.md#b11-which-of-an-ldms-cycles-is-the-extra-one), [B12](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1); Part 3 (b), test 2 |
| [T03MEM](../test-pack/tests/T03MEM/), test 3 | A load from the ROM and the Tube against RAM | For RAM only | The same; RAM loops 1 cs faster | The ROM and Tube waits, [section 1.3](arm1-and-aes.md#13-the-boards-timing) |
| [T04P1MP](../test-pack/tests/T04P1MP/), test 4 part 1 | Where memory repeats | Yes | The same repeats. Two reads differ: what was in RAM at power-on | [Section 1.4](arm1-and-aes.md#14-the-memory-map) |
| [T04P2RX](../test-pack/tests/T04P2RX/), test 4 part 2 | One read at `&2000000`, where nothing is fitted | Yes | The same | [B8](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T05P1RA](../test-pack/tests/T05P1RA/), [T05P2RB](../test-pack/tests/T05P2RB/), test 5 | Odd encodings: do they trap? | No | The same | [B3](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T05Q1](../test-pack/tests/T05Q1/), [T05Q2](../test-pack/tests/T05Q2/), [T05Q4](../test-pack/tests/T05Q4/), test 5 | Three ARM1 quirks: RRX's carry, ROR by a register, a register-shifted LDR | Yes | The same; one loop 1 cs faster | [B9](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1); [section 1.6](arm1-and-aes.md#16-the-shifter) |
| [T06TUBE](../test-pack/tests/T06TUBE/), test 6 | What a call to the host costs | No | Differs: see below | It times the host, not the ARM |
| [T07ADX](../test-pack/tests/T07ADX/), test 7 | The address exception | Yes | The same | [Section 1.5](arm1-and-aes.md#15-what-the-bus-does-on-unusual-accesses) |
| [T08UND](../test-pack/tests/T08UND/), test 8 | Undefined instructions | Yes | The same | They trap, one with a failing condition too |
| [T09DP](../test-pack/tests/T09DP/), test 9 | A checksum of every data-processing form | No | The same | [Section 1.6](arm1-and-aes.md#16-the-shifter) |
| [T10R15](../test-pack/tests/T10R15/), test 10 | What R15 reads and stores | Yes | The same | Part 3 (b), test 10 |
| [T11MODE](../test-pack/tests/T11MODE/), [T11Q6LM](../test-pack/tests/T11Q6LM/), test 11 | Modes and register banks | Yes | The same, stopping where the board stopped | [B5, B6](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T12ENV](../test-pack/tests/T12ENV/), test 12 | The Executive's settings | Yes | The same, with the board's ROM | The board's ROM's own addresses |
| [T13PLC](../test-pack/tests/T13PLC/), test 13 | A loop in each RAM bank, and the 32-word block break | Yes | The same | [Section 1.3](arm1-and-aes.md#13-the-boards-timing) |
| [T17LDRX](../test-pack/tests/T17LDRX/), test 17 | A block break straight after a load | Yes | The same; one loop 1 cs faster | [Section 1.3](arm1-and-aes.md#13-the-boards-timing) |
| [T18TRAP](../test-pack/tests/T18TRAP/), test 18 | What an undefined-instruction trap costs | Yes | The same | Part 3 (b) |
| [T19TUBE](../test-pack/tests/T19TUBE/), test 19 | The Tube chip, from the ARM's side | Yes | Differs in one place: see below | [B19](arm1-and-aes.md#still-open) |

Test 15, a snapshot of memory at start-up, is not in the pack: it is a copy of memory that includes the Executive's own code.

### 2 and 3 December 2026, run by Ian Smallshire

Every value line is the same as the board's, except the timings the column marks as 1 cs off.

| Test | What it asks | AESulator 2.3.1 against the board | What the board showed |
|---|---|---|---|
| [T19TUBE](../test-pack/tests/T19TUBE/), test 19 again | The Tube chip again | The same | [B19](arm1-and-aes.md#still-open) |
| [T20RSH](../test-pack/tests/T20RSH/), test 20 | What a shift by a register costs, and why | The same; one loop 1 cs faster | [B12](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T21LDM](../test-pack/tests/T21LDM/), test 21 | What an LDM costs | The same | [B11](arm1-and-aes.md#b11-which-of-an-ldms-cycles-is-the-extra-one) |
| [T22BLK](../test-pack/tests/T22BLK/), test 22 | The block break, from six places | The same; some loops 1 cs faster | [Section 1.3](arm1-and-aes.md#13-the-boards-timing) |
| [T23LONG](../test-pack/tests/T23LONG/), test 23 | Ten-second loops, for refresh | The same | [B13](arm1-and-aes.md#b13-the-refresh-figures-each-alone) |
| [T24ROR](../test-pack/tests/T24ROR/), test 24 | ROR's carry above 31 | The same | [B9](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T25R10](../test-pack/tests/T25R10/), test 25 | Reads at `&2000000` | The same | [B8](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T26BNK](../test-pack/tests/T26BNK/), test 26 | The banks around a mode change | The same | [B4, B5, B6](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T27SUS](../test-pack/tests/T27SUS/), test 27 | Three forms ARM BASIC uses, timed | The same; loops 1 cs faster | Part 3 (b) |
| [T28FRM](../test-pack/tests/T28FRM/), test 28 | Twelve more forms ARM BASIC uses, timed | The same; some loops 1 cs faster | Part 3 (b) |
| [T29TAK](../test-pack/tests/T29TAK/), test 29 | A Tak program in assembler, twenty times | 565 cs against 566 | [timing-results.md](../test-pack/timing-results.md) |
| [T30UNA](../test-pack/tests/T30UNA/), test 30 | A word load and store at an address not a multiple of 4 | The same | [B1](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T31R10W](../test-pack/tests/T31R10W/), test 31 | Writes at `&2000000` | The same | [B8](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T32JRS](../test-pack/tests/T32JRS/), test 32 | Refresh under a jump with a register shift | The same | [B13](arm1-and-aes.md#b13-the-refresh-figures-each-alone) |
| [T33ADX](../test-pack/tests/T33ADX/), test 33 | A store and an LDM that take the address exception | The same | [Section 1.5](arm1-and-aes.md#15-what-the-bus-does-on-unusual-accesses) |
| [T34SEC](../test-pack/tests/T34SEC/), test 34 | The banks in an instruction's second cycle | The same | [B6](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T35TUB](../test-pack/tests/T35TUB/), test 35 | The Tube's upper half, and a word read of the Tube | The same | [B2, B17](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T36ABS](../test-pack/tests/T36ABS/), test 36 | With 2 MB: what a missing bank reads, and whether a write there is lost | The same | [B7](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |
| [T37REP](../test-pack/tests/T37REP/), test 37 | With 2 MB: where memory repeats | The same | [B7](arm1-and-aes.md#settled-by-the-real-aes-now-in-part-1) |

Every one of these tests has its "before the run" in its source's header. Tests 30 to 37 list each possible answer as a rival, with AESulator's first.

### Where AESulator and the board differ

Apart from clock lines and timings one centisecond off, three kinds of line differ. None is a difference in the ARM or the AES:
- **Test 6, calls to the host.** It times the host's side of the Tube, which depends on the host and on the other ROMs fitted in it. The board's host was a Master 128 with its own ROMs; AESulator's run used an emulated Model B.
- **Test 4 part 1, two reads of RAM.** They read whatever RAM held at power-on. The board's held `&FFFFFFFF`; AESulator starts its RAM at zero (B10, [still open](arm1-and-aes.md#still-open)).
- **Test 19 on 15 November, the host's first read of one Tube register after the test's first reset.** The board gave `&FF`; AESulator gives `&00`. On 2 December the board gave `&00` there too, so the board itself differed between runs. After every other reset AESulator gives the board's byte: the Tube chip, which is Beebium's, keeps the byte as the real one does since Beebium 0.25.1.

## Running a disc yourself

Set up Beebium with AESulator as [the user guide](user-guide.md#running-it) says. Then add the disc to the command line as drive 0, for example `--floppy 0:test-pack/discs/AESTESTS.ssd`, and start the emulator. At the `A*` prompt, type the disc's command. Run each from a fresh start (Ctrl-Break between them):

| Disc | Type | Writes |
|---|---|---|
| AESTESTS, AESTIER2, AESTIER3, AESTIER4 | `*EXEC KEYS`, then a function key; or `*EXEC RUNnn`, as its `-keys.txt` lists | One log per program, `OUTnn` |
| AESTIER8 | `*EXEC !RT`; then `*T1`, `*T2`, `*T3` and `*T4`, each after Ctrl-Break | `OUTRT` (tests 27, 28, 20, 21, 22, 29, 24), `OUT23`, `OUT26`, `OUT25`, `OUT19` |
| AESTIER10 | `*MEM2`, with `ram=2` | `OUT36`, `OUT37` |

Work on a copy of each disc: the programs write their logs onto it. With the ROM Beebium includes, not the board's, a few lines that print the ROM's own addresses or checksums read differently: tests 1, 7 and 12.

## What is not in the pack, and why

- **AESTIER9**, the disc for tests 30 to 35: it also holds Acornsoft's Pascal library, which isn't ours to give. The six programs' sources are in the pack.
- **The Tak, LISP and Prolog discs** behind `timing-results.md`: they hold other people's software (ARM BASIC, ClockSp, Acornsoft's Pascal, the LISP and Prolog systems).
- **The host's own messages** on 15 November, 2 December and 3 December: the host's set-up, kept private. The pack describes the host in one line instead.
- **Test 15's memory snapshot**, and the board's ROM.
- **AESTIER6 and AESTIER7**: two earlier discs, never run on a board and superseded by AESTIER8, which carries their tests. **AESCHECK**: a safety check, never taken to a board.
