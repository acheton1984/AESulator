# Timing results: the real AES and each AESulator release

Every timing result we have for the real AES and for each AESulator release, as evidence for
research (owner, 3 Dec 2026): the Tak programs, SNTest, ClockSp 2.01 and 2.10, the board's timing
loops and the timing tests of the final set (AESTIER8, which carries AESTIER6's and AESTIER7's
tests). One row per measurement, with both board days in one row where both exist. The board's
figures are always the reference. Value results (register banks, empty reads, rotate carries,
Tube registers and the like) are not here: they are in the reading notes,
`results/real-aes-compare.md` and `results/real-aes-2026-12-02/reading.md`.

The real AES's figures are USER (the owner's board runs). Every other figure is emulator output,
which is not evidence about a real board. Each AESulator release was rebuilt from its tag on the
Beebium it shipped with, and run with the 1.00 ROM of 14th August 1986 (`f86bbc48`, called "the
1.01 ROM" below, after its file's name) at the plugin's defaults, as
`tools/board-check.py` runs programs. Diff is the release's figure minus the board's, in the
row's own unit. Each program prints its time once, so each figure is good to one step of its clock
(1 cs, or 10 ms for LISP and Prolog). Started 2 Dec 2026 as the Tak table (step 14.9).

**2.3.0 and 2.3.1 have no column of their own: they time as 2.2.0.** Nothing in their timing
changed: from a fixed start the benchmark run gives the same output as 2.2.0, byte for byte
(emulator output; the tripwire's `--fixed` run, steps 17.1 and 17.3, and for 2.3.1 on Beebium
v0.25.3, step 17.8a). So every 2.2.0 figure here is theirs too. Their logs for the board's tests
are beside the board's in the test pack.

Every release that changes performance adds its column here (PLAN.md, Standing rules).

## The Tak programs

One row for each Tak program on the Tak discs: `arm_tak_1` (`!.Result1`), `arm_tak_2`
(`!.Result2`), the two LISP discs (`!.ResultL`) and the Prolog disc (`!ResultsP`). The last row is
test 29 on AESTIER8, run on 2 Dec only. A minus means the emulator was faster.

| Program | Unit | Real AES, 15 Nov | 1.0.0 | Diff | 2.0.0 | Diff | 2.2.0 | Diff |
|---|---|--:|--:|--:|--:|--:|--:|--:|
| AsTAK1t | cs (hex) | 28 | 23 | -5 | 27 | -1 | 28 | 0 |
| AsTAK2t | cs (hex) | 28 | 24 | -4 | 27 | -1 | 28 | 0 |
| AsTnitf | cs (hex) | 12 | 12 | 0 | 12 | 0 | 12 | 0 |
| BCPLTAK | cs | 49 | 46 | -3 | 49 | 0 | 48 | -1 |
| NorCTAK | s (Executive) | 0.59 | 0.55 | -0.04 | 0.58 | -0.01 | 0.58 | -0.01 |
| NC1TAK | ticks (cs) | 50 | 47 | -3 | 49 | -1 | 49 | -1 |
| BASIC TAK | s | 19.52 | 18.05 | -1.47 | 19.20 | -0.32 | 19.52 | 0 |
| BASIC TAKFP | s | 24.30 | 22.37 | -1.93 | 24.05 | -0.25 | 24.30 | 0 |
| BASIC TAKSCV | s | 0.34 | 0.31 | -0.03 | 0.33 | -0.01 | 0.33 | -0.01 |
| BASIC TAKSTR | s | 47.01 | 44.69 | -2.32 | 46.61 | -0.40 | 47.00 | -0.01 |
| PASLIB PASTAK | cs | 174 | 169 | -5 | 174 | 0 | 174 | 0 |
| PASLb1c PASTAK | cs | 174 | 168 | -6 | 173 | -1 | 174 | 0 |
| AsTAKfs (FPE) | cs (hex) | 757 | 737 | -20 | 758 | +1 | 757 | 0 |
| AsTAKfd (FPE) | cs (hex) | 777 | 758 | -19 | 778 | +1 | 777 | 0 |
| PASLb1c PASTkFP (FPE) | cs | 1051 | 1016 | -35 | 1047 | -4 | 1060 | +9 |
| NC1Tkfp (FPE) | ticks (cs) | 2281 | 2232 | -49 | 2281 | 0 | 2280 | -1 |
| NC1Tkdb (FPE) | ticks (cs) | 1296 | 1269 | -27 | 1296 | 0 | 1295 | -1 |
| LISP (test), interpreted | ms | 44540 | 43380 | -1160 | 44480 | -60 | 44550 | +10 |
| LISP (testc), compiled | ms | 920 | 880 | -40 | 910 | -10 | 910 | -10 |
| Prolog vtak | ms | 13630 | did not run |  | 13640 | +10 | 13630 | 0 |
| Prolog vtakacl | ms | 9270 | did not run |  | 9270 | 0 | 9270 | 0 |
| Prolog vtakacl, test again | ms | 0 | did not run |  | 0 | 0 | 0 | 0 |
| T29 TAK20 (AESTIER8, 2 Dec) | cs | 566 (2 Dec) | 477 | -89 | 546 | -20 | 565 | -1 |

- **Real AES, 15 Nov 2026:** `results/real-aes-2026-11-15/`. The T29 row is from the 2 Dec run, `results/real-aes-2026-12-02/OUTRT`, the same in all three runs.
- **1.0.0:** tag `v1.0.0` (`8b9a78a`, public AESulator repo) on Beebium v0.15.0 (`1c7bd7f`). Plugin `2b33986f3e7f`.
- **2.0.0:** tag `v2.0.0` (`e98e079`) on Beebium v0.20.1 (`79f0e88`). Plugin `1718f8f9292a`.
- **2.2.0:** first measured on `try/2.2.0` (`eaa1cf9`), on Beebium v0.24.1 (`cd1cdf6`), plugin `2ee10a522d23`. It is now main's build after the switch tidy-up (`8d65a5d`, plugin `1c2584d357d2`), the 2.2.0 release, with the same figures: checked again on 3 Dec 2026 (step 16.1), every loop and every program the same, and the tripwire's ClockSp lines, but Prolog vtak, 13640 ms on that run against 13630 here, one step of its 10 ms clock (see Run to run, below).
- **Units:** the assembler programs print their time in hexadecimal centiseconds, shown here in decimal.
- **NorCTAK** prints only its answer. It is timed by the Executive's "Finished after" line (owner, 3 Dec 2026, USER), which this table uses for that row alone. The figures come from a second run of arm_tak_1 on each build, on 3 Dec. The other "Finished after" lines, here and on every disc, are left out: each times the whole command, loading from disc included, beside a time the program prints itself.
- **Prolog on 1.0.0** did not run. Beebium v0.15.0 cannot write to ADFS floppies (HARDWARE.md, the ADFS note), so Prolog stops with "Cannot open file for heap image". Release 1 ran Prolog from a hard-disc copy instead.
- **PASTkFP's +9 cs, and *SPOOL:** on Beebium v0.25.4, 2.3.1 timed PASTkFP at 915 cs without *SPOOL, and in `!RT2`, spooled, PASTkFP 1060, NC1Tkfp 2280, NC1Tkdb 1295, as this table (owner, 11 Dec 2026; emulator output). The board, run by its owner without *SPOOL, gave 915 cs too (USER, his photo, 15 Dec 2026): the +9 cs is the host's spool write, not the ARM, as predicted.

**How far each release sits from the board:** on the 20 rows that every release ran (Prolog
left out), 1.0.0 is on average 6.10% faster than the board, and up to 18% faster (AsTAK1t). 2.0.0
is on average 1.16% off. 2.2.0 is on average 0.55% off, and most of its rows match the board to the last digit. On test
29's long Tak, the gaps are 89 cs, 20 cs and 1 cs.

## SNTest and the two ClockSps

From the same `!.Result1` as the Tak programs: `arm_tak_1`'s SNTest (AsSNTst) and BBC BASIC's ClockSp
2.01 and 2.10, every line. SNTest's S and N lines are times in hexadecimal centiseconds (shown in
decimal) for a looped run of mostly sequential (S) or mostly non-sequential (N) cycles (owner, 3 Dec
2026, USER). ClockSp prints speeds against a 2 MHz BBC B, so a plus here means faster than the board.

| Line | Unit | Real AES, 15 Nov | 1.0.0 | Diff | 2.0.0 | Diff | 2.2.0 | Diff |
|---|---|--:|--:|--:|--:|--:|--:|--:|
| SNTest S | cs (hex) | 445 | 445 | 0 | 445 | 0 | 445 | 0 |
| SNTest N | cs (hex) | 1670 | 1670 | 0 | 1670 | 0 | 1670 | 0 |
| ClockSp 2.01: Real REPEAT loop | MHz | 23.56 | 25.30 | +1.74 | 23.83 | +0.27 | 23.56 | 0 |
| ClockSp 2.01: Integer REPEAT loop | MHz | 17.83 | 18.96 | +1.13 | 18.24 | +0.41 | 17.96 | +0.13 |
| ClockSp 2.01: Real FOR loop | MHz | 28.60 | 30.47 | +1.87 | 28.76 | +0.16 | 28.60 | 0 |
| ClockSp 2.01: Integer FOR loop | MHz | 24.38 | 25.42 | +1.04 | 24.38 | 0 | 24.38 | 0 |
| ClockSp 2.01: Trig/Log test | MHz | 110.96 | 114.66 | +3.70 | 110.96 | 0 | 112.78 | +1.82 |
| ClockSp 2.01: String manipulation | MHz | 28.75 | 29.69 | +0.94 | 28.86 | +0.11 | 28.75 | 0 |
| ClockSp 2.01: Procedure call | MHz | 26.48 | 27.66 | +1.18 | 26.65 | +0.17 | 26.48 | 0 |
| ClockSp 2.01: GOSUB call | MHz | 16.12 | 15.67 | -0.45 | 16.15 | +0.03 | 16.12 | 0 |
| ClockSp 2.01: **Combined Average** | MHz | 35.71 | 37.16 | +1.45 | 35.83 | +0.12 | 35.71 | 0 |
| ClockSp 2.10: Real REPEAT loop | MHz | 23.33 | 25.06 | +1.73 | 23.60 | +0.27 | 23.33 | 0 |
| ClockSp 2.10: Variant REPEAT loop | MHz | 23.33 | 25.21 | +1.88 | 23.60 | +0.27 | 23.33 | 0 |
| ClockSp 2.10: Integer REPEAT loop | MHz | 17.96 | 18.96 | +1.00 | 18.24 | +0.28 | 17.96 | 0 |
| ClockSp 2.10: Real FOR loop | MHz | 28.49 | 30.00 | +1.51 | 28.33 | -0.16 | 28.33 | -0.16 |
| ClockSp 2.10: Variant FOR loop | MHz | 28.49 | 30.00 | +1.51 | 28.33 | -0.16 | 28.49 | 0 |
| ClockSp 2.10: Integer FOR loop | MHz | 24.28 | 25.32 | +1.04 | 24.28 | 0 | 24.28 | 0 |
| ClockSp 2.10: Trig/Log test | MHz | 112.45 | 116.27 | +3.82 | 112.45 | 0 | 112.45 | 0 |
| ClockSp 2.10: String manipulation | MHz | 28.75 | 29.69 | +0.94 | 28.86 | +0.11 | 28.75 | 0 |
| ClockSp 2.10: Procedure call | MHz | 26.41 | 27.68 | +1.27 | 26.58 | +0.17 | 26.50 | +0.09 |
| ClockSp 2.10: GOSUB call | MHz | 16.15 | 15.74 | -0.41 | 16.19 | +0.04 | 16.15 | 0 |
| ClockSp 2.10: **Unweighted Average** | MHz | 32.96 | 34.39 | +1.43 | 33.04 | +0.08 | 32.95 | -0.01 |

- **Real AES, 15 Nov 2026:** `results/real-aes-2026-11-15/!.Result1`.
- **Releases:** the same builds as the Tak programs, from a run of `arm_tak_1` on 3 Dec 2026.
- **Run to run:** a ClockSp line's last digit can move between runs. 2.2.0's Combined Average read 35.71 here, and 35.72 on other runs, including the tripwire's. 1.0.0's read 37.16 here and 37.17 once.

**How far each release sits from the board:** all three time SNTest's S and N exactly as the board
does. 1.0.0's two averages are about 4% fast (its GOSUB lines alone are slower than the board's).
2.0.0 is within 0.41 MHz on every line. 2.2.0 matches the board on 15 of the 20 speed lines, and
its two averages are within 0.01.

## The board's 26 timing loops (15 Nov 2026, five again on 2 Dec)

board-check's 26 rows, from the 15 Nov exec files (OUT02 to OUT18) on their frozen discs. The
2 Dec column has the five loops that the final set ran again unchanged: test 2's RSH is test 20's
RS1, and test 17's INB, PLAIN, EARLY and XLDR are test 22's loops of the same names. Each release's
figure is from its own run of the 15 Nov exec files. When the three passes of a loop differ, all
are shown (104/105). For a row where the board allows two figures, Diff is the gap to the nearer one.

| Loop | File | Real AES, 15 Nov | Real AES, 2 Dec | 1.0.0 | Diff | 2.0.0 | Diff | 2.2.0 | Diff |
|---|---|--:|--:|--:|--:|--:|--:|--:|--:|
| MOV | OUT02 | 105 | — | 105 | 0 | 105 | 0 | 105 | 0 |
| FAIL | OUT02 | 105 | — | 105 | 0 | 105 | 0 | 105 | 0 |
| RSH | OUT02 | 152 | 152 | 104 | -48 | 152 | 0 | 152 | 0 |
| B | OUT02 | 105 | — | 104 | -1 | 104 | -1 | 104 | -1 |
| LDR | OUT02 | 105 | — | 104 | -1 | 104 | -1 | 104 | -1 |
| STR | OUT02 | 105 | — | 104 | -1 | 104 | -1 | 104 | -1 |
| LDM4 | OUT02 | 145 | — | 125 | -20 | 145 | 0 | 145 | 0 |
| LDM8 | OUT02 | 127 | — | 116 | -11 | 127 | 0 | 127 | 0 |
| LDM12 | OUT02 | 120 | — | 112 | -8 | 120 | 0 | 120 | 0 |
| STM4 | OUT02 | 104 | — | 104 | 0 | 104 | 0 | 104 | 0 |
| STM8 | OUT02 | 105 | — | 105 | 0 | 105 | 0 | 105 | 0 |
| STM12 | OUT02 | 105 | — | 105 | 0 | 105 | 0 | 105 | 0 |
| LDMIN | OUT13 | 145 | — | 125 | -20 | 145 | 0 | 145 | 0 |
| LDMX | OUT13 | 165 | — | 125 | -40 | 165 | 0 | 165 | 0 |
| INB | OUT17 | 104 | 104/105 | 104 | 0 | 104 | 0 | 104 | 0 |
| PLAIN | OUT17 | 112 | 112 | 112 | 0 | 112 | 0 | 112 | 0 |
| EARLY | OUT17 | 119 | 119 | 112 | -7 | 119 | 0 | 119 | 0 |
| XLDR | OUT17 | 104 or 105 | 104/105 | 112 | +7 | 104 | 0 | 104 | 0 |
| Q4 loop | OUT05Q4 | 104 | — | 104 | 0 | 104 | 0 | 104 | 0 |
| Q4 control | OUT05Q4 | 105 | — | 104 | -1 | 104 | -1 | 104 | -1 |
| ROM LDR | OUT03 | 76 | — | 76 | 0 | 76 | 0 | 76 | 0 |
| ROM LDRB | OUT03 | 76 | — | 76 | 0 | 76 | 0 | 76 | 0 |
| Tube LDRB | OUT03 | 38 | — | 38 | 0 | 38 | 0 | 38 | 0 |
| CTRL | OUT18 | 104 | — | 104 | 0 | 104 | 0 | 104 | 0 |
| CALL | OUT18 | 105 | — | 105 | 0 | 105 | 0 | 105 | 0 |
| TRAP | OUT18 | 103 | — | 104 | +1 | 104 | +1 | 103 | 0 |

- **Real AES:** 15 Nov is board-check's own figures (`tools/board-check.py`, `ROWS`, from `results/real-aes-2026-11-15/`); 2 Dec is `results/real-aes-2026-12-02/OUTRT`, tests 20 and 22, all three runs.
- **Releases:** the same builds as the Tak programs, runs of 2 Dec 2026. board-check ran against each release's own test harness (`aes_host.py` from its tag) without any change to the board-check code, so all three columns are filled.
- **On the 2 Dec copies of the five loops** (AESTIER8, run as the board ran it), each release reads the same as in its own column, so they have no rows of their own.
- **ROM:** the brief names the 1.01 ROM. board-check itself uses the board's ROM, and on that ROM 2.2.0 also had all 26 loops within 1 cs (step 14.8).

**How far each release sits from the board:** 1.0.0 has 18 of 26 loops within 1 cs. It is far out
on the register shift (−48), the LDMs (−8 to −40) and the block-break loops (±7), which are the
rules that Phase 6 later corrected. 2.0.0 has all 26 within 1 cs, and 2.2.0 has all 26 within 1 cs
with TRAP now exact.

## AESTIER8's timing tests (2 Dec 2026)

The board ran AESTIER8 only (AESTIER6 and AESTIER7 were never sent; their tests are on it). Each
release ran it as the board did, from a fresh boot on a copy of the disc: `*EXEC !RT` (tests 27, 28,
20, 21, 22, 29 and 24) and `*T1` (test 23). The table has every timed loop of tests 27, 28, 20, 21,
22 and 23, apart from five that are the 15 Nov loops run again: test 20's RS1 and test 22's INB,
PLAIN, EARLY and XLDR, which are in the loop table's 2 Dec column. Test 29's long Tak is with the Tak
programs. Tests 24, 25, 26 and 19 print values, not times. Each figure is a loop's runs in cs (three
for `!RT`, two for test 23; 104/105 when they differ). Diff is the gap to the nearest of the
board's runs.

| Test | Loop | Real AES, 2 Dec | 1.0.0 | Diff | 2.0.0 | Diff | 2.2.0 | Diff |
|---|---|--:|--:|--:|--:|--:|--:|--:|
| T27 | BL0 | 105 | 104 | -1 | 104 | -1 | 104 | -1 |
| T27 | BL3 | 105 | 104 | -1 | 104 | -1 | 104 | -1 |
| T27 | TEQ0 | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T27 | TEQ3 | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T27 | LDRB0 | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T27 | LDRB3 | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T28 | FB | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T28 | FBL | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T28 | FTEQ | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T28 | FLDM | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T28 | ADDSH | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T28 | ADDPC | 105 | 104 | -1 | 104 | -1 | 104 | -1 |
| T28 | LDRPRE | 105 | 104 | -1 | 104 | -1 | 104 | -1 |
| T28 | LDM1W | 129 | 55 | -74 | 105 | -24 | 129 | 0 |
| T28 | LDM2W | 105 | 65 | -40 | 104 | -1 | 104 | -1 |
| T28 | LDMPCW | 119 | 76 | -43 | 104 | -15 | 119 | 0 |
| T28 | STM1W | 105 | 105 | 0 | 105 | 0 | 105 | 0 |
| T28 | STM2W | 105 | 104 | -1 | 104 | -1 | 104 | -1 |
| T20 | RS0 | 152 | 104 | -48 | 152 | 0 | 152 | 0 |
| T20 | RS31 | 152 | 104 | -48 | 152 | 0 | 152 | 0 |
| T20 | IN | 104/105 | 82 | -22 | 104 | 0 | 104 | 0 |
| T20 | X16 | 104 | 89 | -15 | 104 | 0 | 104 | 0 |
| T20 | X24 | 112 | 89 | -23 | 112 | 0 | 112 | 0 |
| T21 | LDM1 | 129 | 55 | -74 | 104 | -25 | 129 | 0 |
| T21 | LDM2 | 104 | 64 | -40 | 104 | 0 | 104 | 0 |
| T21 | IN | 104 | 78 | -26 | 104 | 0 | 104 | 0 |
| T21 | X16 | 117 | 85 | -32 | 117 | 0 | 117 | 0 |
| T21 | BCTL | 104 | 104 | 0 | 104 | 0 | 104 | 0 |
| T21 | LDMPC | 104 | 81 | -23 | 104 | 0 | 104 | 0 |
| T22 | X20 | 104/105 | 112 | +7 | 104 | 0 | 104 | 0 |
| T22 | X4 | 112 | 112 | 0 | 112 | 0 | 112 | 0 |
| T23 | MOV | 1049 | 1049 | 0 | 1049 | 0 | 1049 | 0 |
| T23 | B | 1049 | 1049 | 0 | 1049 | 0 | 1049 | 0 |
| T23 | CALL | 1050 | 1050 | 0 | 1050 | 0 | 1050 | 0 |
| T23 | TRAP | 1032 | 1048 | +16 | 1048 | +16 | 1032 | 0 |

- **Real AES, 2 Dec 2026:** `results/real-aes-2026-12-02/OUTRT` (runs R1 to R3) and `OUT23` (R1 and R2), on the board's own ROM. The releases ran with the 1.01 ROM.
- **Releases:** the same builds as the Tak programs, from runs of AESTIER8 on 3 Dec 2026.

**How far each release sits from the board:** counting within 1 cs as agreement, as board-check
does, 1.0.0 matches 20 of the 35 loops, 2.0.0 31 and 2.2.0 all 35. 2.0.0's four misses are the
one-register LDMs and the LDM into R15 with writeback (tests 21 and 28), and test 23's TRAP
(1048 against 1032): what the board showed on 2 Dec, and 2.2.0 corrected.
