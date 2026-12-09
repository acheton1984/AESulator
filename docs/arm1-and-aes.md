# The ARM1 and the AES

This document describes the ARM1 and Acorn's ARM Evaluation System (AES) as we understand them. It draws on Acorn's documents and on tests on a real AES. The ARM1 and the later ARM2 overlap broadly, but this document is about the ARM1: the differences are in Acorn's ARM2 datasheet (DS87, chapter 13), at <https://home.marutan.net/arcemdocs/>. Part 1 is the reference, in tables. Part 2 says what is still not known, and what AESulator does there. Part 3 gives the evidence, and Part 4 lists the sources.

## Part 1: the reference

Every row of Part 1 says where its fact comes from:
- **Doc**: one of Acorn's documents, named by its short name from Part 4.
- **Board**: a test on the real AES, by its number (Part 3 (b)).
- **Reasoning**: worked out from the circuit, the Executive's source or another row. It was not measured.

Where AESulator still has a switch for a row (a behaviour switch in AESulator's source, Part 2), the row names it.

### 1.1 The processor

This table describes the processor as a program sees it.

| What | The ARM1 | Source |
|---|---|---|
| Modes | User (USR), fast interrupt (FIQ), interrupt (IRQ), supervisor (SVC) | Doc: SW p.5 |
| Registers | 25 in all: R0 to R15 (USR)<br>plus FIQ's own R10 to R14<br>and IRQ's and SVC's own R13 and R14 | Doc: SW p.5; DS87 13.3. The FIQ bank was not tested |
| R15 | One register holding:<br>the PC (26 bits, word-aligned)<br>the flags N, Z, C, V<br>the masks I and F<br>the mode | Doc: SW p.5 |
| Instruction classes | Data processing, LDR and STR, LDM and STM, B and BL, SWI | Doc: HW pp.1-13; DS87 13.3 |
| Reading R15 | The instruction's address + 8; + 12 when read in its second cycle (after a shift by a register, or as the value an STR or STM stores) | Doc: SW pp.1, 17; Board: test 10 |
| Vectors | `&00` reset, `&04` undefined, `&08` SWI, `&0C` prefetch abort, `&10` data abort, `&14` address exception, `&18` IRQ, `&1C` FIQ | Doc: SW 3.2 |
| Undefined instructions | Those whose bits 27 to 24 are 1100, 1101 or 1110; they trap, at `&04` | Doc: SW p.36, SW85 pp.6, 19; Board: test 8 |
| An undefined instruction whose condition fails | Still traps | Doc: DS87 13.3; Board: test 8 |
| R14_svc after reset | The PC less 4 | Reasoning: SW p.28 prints "SVC register R4", read as R14. Switch `cpu.reset_r14` |
| When an interrupt is seen | At the end of each instruction, with no delay | Reasoning: the ARM2 has a cycle's delay, but DS87 5.3.1 describes the ARM2 only, so no delay is assumed |

### 1.2 Instruction cycles

This table shows how long each instruction takes. Each row gives three costs: from the ARM1's own manuals (SW p.32, SW85 p.21); as measured on the AES, also in ticks; and from Acorn's ARM2 datasheet (DS87 section 9.16), for its I cycles. A **tick** is one cycle of the board's 20 MHz crystal: 50 ns.

A cycle is one of three kinds (DS87 section 7.1): **S**, sequential, to the word after the last one; **N**, non-sequential; or **I**, internal, with no memory access. S and I cycles take 3 ticks, and N cycles take 6. Each cost includes fetching the instruction itself.

The ARM2 column is there to place the I cycles. The ARM1's manuals count an I cycle as an S cycle (Doc: SW p.32). The ARM2's datasheet shows where the I cycles fall (Doc: DS87 9.16). The ARM1's are placed the same way (Reasoning; the board's cycle shapes fit it: Board, tests 20, 22).

The times are for code and data in RAM. An instruction can take a little longer if RAM is being refreshed, or if it crosses a block boundary (section 1.3). An ARM2 cost in *italics* differs from the ARM1's cost on the AES. **AES** marks a row where our measurements differ from the ARM1's manuals.

| Instruction | ARM1 manuals | On the AES | Ticks | ARM2 | Source |
|---|---|---|---|---|---|
| Data processing | 1S | 1S | 3 | 1S | Doc; Board: test 2 |
| ... shift by a register | + 1S (SW p.32) | **AES:** + 1I, and the next fetch is N | 9 | + 1I (DS87 9.2; 9.16's summary gives + 1S) | Board: tests 2, 20 |
| ... writing R15 | + 1S + 1N | + 1N + 1S (the pipeline refilled) | 12 | + 1S + 1N | Doc: SW p.32, DS87 9.16 |
| LDR | 2S + 1N | 1S + 1N (the data) + 1I | 12 | 1S + 1N + 1I | Doc; Board: test 2 |
| ... offset shifted by a register | + 1S (SW85 p.21, SW p.32) | + 1I | 15 | *N/A* | Board: test 5 Q4 |
| ... loading R15 | + 1S + 1N | + 1N + 1S; a refresh may start under the I cycle (section 1.3) | 21 | + 1S + 1N | Doc; Board: tests 23, 32 |
| STR | 2N | 1S + 1N (the data), and the next fetch is N | 12 | 2N | Doc; Board: test 2 |
| LDM of n registers | (n+1)S (SW p.32); (n+1)S + 1N (SW85 p.21) | **AES:** nS + 1N + 1I, the first data cycle N, an I cycle after the last word | 3n + 9 | nS + 1N + 1I | Board: tests 2, 13, 21 |
| ... of one register | 2S, or 2S + 1N | **AES:** 1S + 1N + 2I, one I cycle more than the formula above gives for one register: the cost of two | 15 | *1S + 1N + 1I* | Board: tests 21, 28, 29 |
| ... loading R15 | + 1S + 1N | + 1N + 1S; a refresh may start under the I cycle | + 9 | + 1S + 1N | Doc; Board: test 21 |
| STM of n registers | (n-1)S + 2N | the same: the first data cycle N, the next fetch N | 3n + 9 | (n-1)S + 2N | Doc; Board: test 2 |
| B, BL | 2S + 1N | 2S + 1N | 12 | 2S + 1N | Doc; Board: test 2 |
| SWI, the undefined trap | 2S + 1N | 2S + 1N | 12 | 2S + 1N | Doc; Board: test 18 (the trap) |
| IRQ, FIQ entry | not given | 2S + 1N, as SWI | 12 | 2S + 1N | Reasoning: not timed |
| A failed condition | 1S | 1S, except an undefined instruction, which traps | 3 | 1S | Doc; Board: test 2 |

### 1.3 The board's timing

This table gives how long each kind of memory cycle takes on the board, and how refreshing the RAM slows the ARM.

| What | Value | Source | Switch |
|---|---|---|---|
| The crystal | 20 MHz; one tick is 50 ns | Doc: HW circuit diagram; a photograph of a board | |
| The board's logic clock | The crystal divided by 3: 3 ticks | Doc: HW 5.1.3 | |
| RAM S cycle, and an I cycle | 3 ticks (150 ns) | Doc: SW p.33; Board: test 2 | |
| RAM N cycle | 6 ticks (300 ns)[^chase] | Doc: SW p.33; Board: test 2 | |
| The block break | RAM works in blocks of 32 words (address bits A2 to A6). An S cycle in RAM costs 6 ticks, like an N cycle, when the cycle before it was at a block's last word. That cycle may be a memory cycle or an internal one | Reasoning: HW 5.1.4's equations; Board: tests 13, 17, 22 | |
| ROM cycle | 6 ticks plus a wait of 8 logic clocks: 30 ticks (1.5 µs), sequential or not | Reasoning: HW 5.1.5's equations; Board: test 3's ROM loads | `time.rom_wait` (8) |
| Tube cycle | 6 ticks plus a wait of 2 logic clocks: 12 ticks; no wait for the host's 2 MHz clock | Reasoning: HW 5.1.5, 5.3; Board: test 3's Tube loads | `time.tube_wait` (2) |
| A cycle where nothing answers | Region 10 (`&2000000`-`&2FFFFFF`): 6 ticks, no wait. The Tube's upper half (`&1800000`-`&1FFFFFF`): as the Tube. A missing RAM bank (2 MB): as RAM | Reasoning: the selects in HW 5.1.5 | |
| Refresh request | Every 192 ticks (9.6 µs) | Reasoning: HW 5.1.2's refresh counter; Board: tests 2, 23 fit to 0.07% | `time.refresh_period` (192) |
| Refresh cost | 9 ticks, during which the ARM's clock stops | Reasoning: HW p.36's five clocks; Board: as above | `time.refresh_cost` (9) |
| When a refresh may start | A request waits for the end of a cycle where one can start: any N cycle (the 6-tick cycle of a block break included), any cycle outside RAM, or an I cycle whose address is a block's last word. No other S or I cycle in RAM lets one start | Reasoning: HW 5.1.4; Board: test 2's loops | |
| ... under the I cycle of a load into R15 | It starts under that cycle, so before the jump's N fetch it costs 6 ticks, not 9. After any other I cycle it is held back | Board: tests 23, 32; Reasoning: HW 5.1.4 | |

[^chase]: A contemporary public description: [David Chase's post of 31 October 1988 to comp.arch](https://groups.google.com/g/comp.arch/c/9R3sa6pmWgY/m/R3wr63pFSycJ), in the thread "RISC vs CISC", written from a 1985 ARM manual. It gives the same 20 MHz clock divided by 3 for S cycles and by 6 for N cycles, the 25 registers and no multiply (Part 4, Chase 1988). Sophie Wilson of Acorn replied on 2 November 1988 (Wilson 1988, Part 4) that his timings came from an ARM Evaluation System, run at 3.3 and 6.6 MHz: the crystal divided by 6 and by 3.

### 1.4 The memory map

This table shows what answers at each address. The top address bits, A25 and A24, pick one of four regions; each region is named by those two bits, so region 10 is `&2000000` to `&2FFFFFF`. A data address above `&3FFFFFF` raises the address exception (section 1.5).

| Addresses | What answers | Source | Switch |
|---|---|---|---|
| `&0000000`-`&0FFFFFF` | RAM, in 1 MB banks picked by A20 and A21. A22 and A23 are ignored, so RAM repeats every 4 MB: at +4, +8 and +12 MB, but not +1 or +2 MB | Doc: HW 5.1.2; Board: test 4 (4 MB fitted), test 37 (2 MB) | |
| ... with 2 MB fitted | Banks 0 and 1 on the main board, repeating every 4 MB as with 4 MB: at +4, +8 and +12 MB. Banks 2 and 3 (`&200000`-`&3FFFFF`, and their repeats) have no RAM | Reasoning: HW circuit (the card answers RAS2 and RAS3); Board: test 37 | |
| ... at reset | The ROM also appears at address 0, until the first write to any address | Doc: HW p.35 (the latch equation has no address term) | `boot.latch` (any write) |
| `&1000000`-`&17FFFFF` | The Tube's eight registers, picked by A2 to A4, repeating every 32 bytes | Reasoning: HW 5.3; Board: test 3 (`&1000000` only) | |
| `&1800000`-`&1FFFFFF` | Nothing answers | Board: test 35 | |
| `&2000000`-`&2FFFFFF` (region 10) | Nothing answers, and nothing aborts | Board: tests 4b, 25, 31 | |
| `&3000000`-`&3FFFFFF` | The 16 KB Executive ROM, repeating every 16 KB; a write is ignored, but still clears the boot latch | Doc: HW p.34; Board: test 4 | |

### 1.5 What the bus does on unusual accesses

This table says what the board does on unusual accesses, and what a read gives.

Several rows use the **bus's last word**: whatever the 32 data lines last carried. On a load this is the ARM's latest fetch, the word two after the load.

| Access | What happens | Source | Switch |
|---|---|---|---|
| A word load at an unaligned address | The word at the address with its low two bits cleared, rotated right so that the addressed byte is in bits 0-7 | Board: test 30 | |
| A word store at an unaligned address | The low two bits are ignored: the whole word is stored at the aligned address | Board: test 30 | |
| A read where nothing answers (region 10, the Tube's upper half) | The bus's last word, or its byte on that lane for a byte load; no abort | Board: tests 25, 35 | |
| A write to region 10 | Lost | Board: test 31 | |
| A word read of a Tube register | The register's byte in bits 0-7 and the bus's last word in bits 8-31 | Board: test 35 | |
| A byte read of a Tube register with A0 or A1 set | It reaches the same register. But the byte comes from a lane of the data bus that the Tube does not drive, so it is the bus's last word's byte | Reasoning: only D0-D7 reach the chip (HW 5.3) and A0, A1 pick the lane (HW 3.4) | |
| A word write to the Tube | The register gets the low byte | Reasoning: as the row above | |
| A read of a missing RAM bank (2 MB) | The bus's last word, or its byte on that lane for a byte load | Board: test 36 | |
| A write to a missing RAM bank (2 MB) | Lost: it reaches no other bank, and a read there still gives the bus's last word | Board: test 36 | |
| A data address above `&3FFFFFF` | The address exception: vector `&14`, R14 = the instruction + 8, so it can be run again. A code address never raises it | Doc: SW 3.2, p.29; Board: test 7 | |
| ... on an LDR or STR | The cycle runs as a read at the low 26 bits, so a store writes nothing; the base is not written back | Board: tests 7, 33 | |
| ... on an LDM or STM | Only the first address is checked; later words wrap within 26 bits | Board: test 7 | |
| ... on an LDM's first address | No register is loaded; the base is still written back, in all 32 bits | Board: test 33 | |
| ... on an STM's first address | Nothing is written: the cycles run as reads. The base is still written back, as for the LDM: AESulator's choice, not tested on the board | Reasoning: as the store and the LDM, test 33 | |
| A data abort | Never: the board wires the ABORT pin to 0 V, and there is no memory manager | Doc: HW circuit diagram, parts list | the `abort` setting (an aid, not a guess) |
| The instruction just after a mode change | A read of a banked register in its first cycle gives the old and new banks' values ORed, and the new bank keeps the OR. A read in its second cycle (Rm, or Rn of a register shift) gets the new bank alone. A write goes to the new bank only | Board: tests 11, 26, 34 | |
| `LDM ...^` without the PC, in a privileged mode | Loads the registers of the mode it runs in, as if there were no `^` | Board: tests 11, 26 | |
| `LDMFD R13!,{PC}^` | Writes back R13 of the mode it runs in, whatever mode the loaded word selects | Board: tests 11, 26 | |
| `STM ...^` in a privileged mode | Stores the user registers | Doc: SW pp.24, 40, SW85 p.16. Reasoning: Acorn's floating-point emulator (V16, 26-Mar-86) saves the user's registers with `STMDB sp,{r0-r15}^` on every floating-point trap, and restores them; the board ran Pascal through it (15 Nov, PASTkFP). Tests 11 and 26 also read the user registers this way | |
| STR and STM of R15 | Store the instruction's address + 12, with the PSR | Doc: SW p.24; Board: test 10 | |

### 1.6 The shifter

This table gives the shifter's results where they are unusual.

| What | Result | Source |
|---|---|---|
| RRX with S | The carry out is bit 0 OR bit 31 (an ARM1 bug) | Doc: SW p.18, DS87 13.2; Board: test 5 Q1 |
| A shift by a register holding 0 | Changes nothing and keeps the carry | Doc: SW pp.14-15; Board: test 5 Q2 |
| ROR by a register holding more than 31 | The carry is bit 31 at every multiple of 32, and 0 at every other amount. The manuals give 0 at multiples of 32 too | Board: tests 5 Q2, 9, 24 |
| Bit 7 of a register-shift field set | Ignored: an ordinary register shift, with no trap | Board: test 5 part 1 |

The ARM2's datasheet lists five ARM1 bugs (DS87 13.2):
1. RRX's carry (above).
2. The carry of ROR by a multiple of 32. The board gave bit 31, not 0 (above).
3. A false abort on an LDM of one register at a page's end.
4. An `LDM ...^` of one register writing back to the wrong bank. The board shows its own rule (section 1.5).
5. An abort during an internal cycle.

Bugs 3 and 5 need an abort, so they cannot arise on an AES.

### 1.7 The AES in brief

The AES is Acorn's 1986 second processor for the BBC Micro: an ARM1 driven from a 20 MHz crystal. It has 2 MB of RAM on the main board and 2 MB on a daughter board, and it joins the host through the Tube (HW p.23).

- **The ROM:** a 27128, one byte wide (HW p.34).
- **The Tube chip:** the same part as in Acorn's other second processors. Its PIRQ output drives the ARM's IRQ and its PNMI drives FIQ. The host's reset line holds the ARM in reset for as long as it is active (HW 5.3, the circuit diagram).
- **The Executive:** the control program in the ROM. It sizes RAM from `&1000` in 1 KB steps, shows its banner (`Acorn ARM Second Processor 4096K` with 4 MB; two known images leave out `Acorn`), and waits at its `A*` prompt. Known versions:
  - 1.00, dated 6th June and 14th August 1986;
  - Brazil -.006 (11th July 1986) and -.005 (8th August 1986).
- **Speed:** ClockSp 2.01 gave a Combined Average of 35.71 on the real AES; two other AESes were reported at 35.68 and 35.73. ClockSp 2.10 gave an Unweighted Average of 32.96. Timings of the Tak programs in the AES's languages are in the "Tak on ARM" thread: <https://stardot.org.uk/forums/viewtopic.php?t=33256>.

## Part 2: what is not known, and what AESulator does

AESulator follows Part 1. Where something is not known, AESulator makes a choice. Where the documents conflict or say nothing, that choice is a named switch with a default. There are two kinds:
- **Beebium settings:** three, `rom`, `ram` and `abort` (see [the user guide](user-guide.md)). `abort` is an aid for programmers, not a guess about the board. `off`, the default, matches the board, which never aborts. `strict` aborts any access outside the RAM, the Tube's registers and the ROM, once a program has entered user mode.
- **Build-time switches:** the rest. They are fields of `ArmOptions` in the plugin's `ArmCore.hpp` and `AesOptions` in its `AesOptions.hpp`, changed by editing a default and rebuilding. They are named here as in `AesOptions.cpp`'s table: `time.rom_wait` is the field `time_rom_wait`, and `cpu.reset_r14` is `reset_r14` in `ArmOptions`. Eight of the nine are guesses about the board, and each is named under "Still open" below. The ninth, `access.check`, is an aid like `abort`: off by default, it can count suspect accesses (a write to the ROM, a word access to the Tube), or abort them when `abort` is not off.

When the real AES settled a behaviour that had been a switch, the switch became plain code: twelve in 2.2.0, and nine more in 2.3.0. Each item has a B number, under which Part 3 gives its evidence.

### Settled by the real AES, now in Part 1

These items were once unknown. The real AES settled each, so each is now a row of Part 1 and has no switch. The last column names the old switch and, where AESulator behaved differently before, what it did.

| Item | Settled by | Part 1 | Was |
|---|---|---|---|
| B1 | An unaligned word access: loads rotated, stores ignore the low bits | 1.5 | `cpu.word_unaligned`; to 2.2.0 a load also ignored the low bits |
| B2 | A word read of the Tube: the bus's last word in bits 8-31 | 1.5 | `tube.width`; to 2.2.0 those bits read `&FF` |
| B3 | Bit 7 of a register shift: ignored | 1.6 | `cpu.enc_a_bit7` |
| B4 | `LDM ...^` in a privileged mode: its own bank | 1.5 | `cpu.ldm_user_bank`; to 2.1.0 the user bank |
| B5 | `LDMFD R13!,{PC}^`: writes back its own mode's R13 | 1.5 | `cpu.ldm_pc_wb`; to 2.1.0 the user's R13 |
| B6 | The banks after a mode change: the OR in the first cycle, the new bank in the second | 1.5 | `cpu.mode_delay`; to 2.1.0 the old bank |
| B7 | A 2 MB board: a missing bank reads the bus's last word, a write there is lost, and RAM repeats every 4 MB, as with 4 MB | 1.4 | `ram.absent_bank`, `ram.repeat`; to 2.2.0 a missing bank read `&FFFFFFFF` |
| B8 | A read at `&2000000`: the bus's last word; a write there is lost | 1.4, 1.5 | `region10.read`, `region10.write`; to 2.1.0 `&FFFFFFFF` |
| B9 | ROR by a register holding 64 or more | 1.6 | `cpu.ror_reg_carry` |
| B12 | Why a register shift costs a cycle more: the next fetch is N | 1.2 | `time.reg_shift_next` |
| B17, in part | Nothing answers at `&1800000`: the bus's last word | 1.4, 1.5 | `tube.addr_decode`; to 2.2.0 `&FF` |
| Address exceptions | A store writes nothing; an LDM whose first address faults loads nothing | 1.5 | `adx.store_to_load`, `ldm.fault_loads`; to 2.2.0 an LDM loaded every register |
| Refresh after a load into R15 | Starts under its I cycle, 6 ticks | 1.3 | `time.refresh_internal` (coded in 2.2.0) |

### Still open

#### B2, the rest. A word write to the Tube

**Not tested.** AESulator sends the low byte, as the wiring suggests. No switch.

#### B10. RAM contents at power-on

**Not known:** what a real board's RAM holds at power-on. It will differ between boards. **AESulator:** RAM is cleared to 0, and kept through Break. **Switch:** `ram.power_on`, default zero.

#### B11. Which of an LDM's cycles is the extra one

**Not known:** which cycle is the extra one. The board showed an I cycle at the end of an LDM, not an N fetch, and one cycle more for a single register. **AESulator:** the first data cycle is N, an I cycle follows the last word, and the next fetch is S. For one register it adds a second I cycle. No switch.

#### B13. The refresh figures, each alone

**Not tested:** the period and the cost each alone. The board confirms their ratio to 0.07%. **Not known:** whether I cycles other than the one after a load into R15 let a refresh start. A register shift's does not (test 32); a load into another register is untested. **AESulator:** 192 and 9 ticks, and 6 after a load into R15. **Switches:** `time.refresh_period`, `time.refresh_cost`.

#### B14. The block break on other cycles

**Not tested:** cycles other than data and a plain fetch, the two the board showed it for. **AESulator:** charges it on every S cycle in RAM after a block's last word. No switch.

#### B15. A code fetch from the ROM, and a write to the Tube

**Not timed** on the board. Part 1's costs come from the circuit. The circuit leaves open whether a ROM or Tube cycle starts as an N or an S cycle. **AESulator:** costs them the same as a load. **Switches:** `time.rom_wait`, `time.tube_wait`.

AESulator runs an instruction that might reach the Tube only once the host has caught up, so the host never sees an access from its future. Such an instruction is one whose address could be within 4,096 bytes of the Tube, or comes through a register. This is a choice of the emulator, not a fact about the board.

#### B16. How long the IRQ, FIQ and abort entries take

**Not known:** how long they take. Only the undefined-instruction entry was timed. **AESulator:** costs each as an SWI. No switch.

#### B17, the rest. The Tube's repeats

**Not tested:** the repeat every 32 bytes; the board used only `&1000000`. **AESulator:** as Part 1. No switch.

#### B18. How the host's reset holds the ARM1

**Not known:** how long the host holds the reset line. No document gives it. **AESulator:** holds the ARM1 while the line is active, and restarts it when the line lets go. **Switch:** `tube.prst_level`, default holds.

#### B19. The Tube chip's first read after a reset

**Settled in part:** the real chip keeps register 3's byte through a reset. It gives that byte on the host's first read, flagged valid: the last byte the parasite (the AES side) wrote, where one was written. Where none was, it gave `&FF` on one run and `&00` on another. **AESulator:** uses Beebium's Tube chip, so it gives whatever that chip gives. Since Beebium 0.25.1 that chip does as the board did: after a reset the register holds one byte, the oldest waiting, or, with none waiting, the last byte the parasite put on the Tube through any register (Beebium #329). Test 19 then gives the board's byte after every reset but its first, where the board gave `&FF` on one run and `&00` on the other, and AESulator gives `&00`. No switch.

#### Smaller choices

Two smaller choices were not tested: R14_svc after reset, R15 - 4 (section 1.1, switch `cpu.reset_r14`), and when the boot latch clears, at the first write to any address (section 1.4, switch `boot.latch`).

## Part 3: the evidence

The evidence is of four kinds: what the documents say; what the real AES measured; what was worked out from the circuit diagram and the Executive's source; and what is assumed.

A program run on AESulator is never evidence about a real board, and none is used here.

### (a) The documents

Each document is named by its short name from Part 4.

- **SW, the 1986 Software Reference Manual.**
  - pp.1 and 17: the PC reads 8 ahead.
  - p.5: the registers, the modes and R15's layout.
  - Sections 3.2 and 3.3: the vectors, and address exceptions only for data addresses above 64 MB.
  - p.14: bit 7 of a register shift printed 0.
  - pp.14-15: a shift by 0 keeps the carry.
  - p.18, "The First Devices": RRX's carry, and 0 for ROR above 31.
  - p.24: LDM and STM with R15 and `^`.
  - p.29: R14 after a data abort.
  - p.32: each instruction's cost.
  - p.33: S and N cycles of 3 and 6 ticks.
  - p.36: the undefined instructions trap.
  - An unaligned word access is "not defined" (B1).
- **SW85, the 1985 CPU Software Manual.**
  - p.5: a mode change does not take effect at once (B6).
  - pp.6 and 19: the undefined instructions trap.
  - p.10: bit 7 of a register shift printed "x".
  - p.12: RRX and ROR as SW p.18.
  - pp.15-16: LDM and STM writeback, and `^`.
  - p.21: LDM (n+1)S + 1N, and the extra 1S of a register-shifted LDR or STR offset.
- **HW, the Hardware Reference Manual and its circuit diagram.**
  - pp.1-13: the instruction classes.
  - p.23: 2 MB on the board and 2 MB on a daughter board.
  - p.34: the 27128 ROM and the wait signal.
  - p.35: the boot latch.
  - p.36: five clocks from one RAM access to the next through a refresh.
  - 5.1.2: the bank select by A20 and A21, and the refresh request.
  - 5.1.3: the divide by three.
  - 5.1.4: the clock logic, the block break, and the refresh's start.
  - 5.1.5: the ROM and Tube selects and waits.
  - 5.3: the Tube's wiring.
  - The circuit diagram: the 20 MHz crystal, the ABORT pin at 0 V, the refresh counter, the reset wiring, the card's connector carrying RAS2 and RAS3.
  - The parts list: no memory manager.
- **DS87, the ARM2 datasheet.**
  - Section 7.1: the cycle types.
  - Section 9.16: the instruction speeds that section 1.2 starts from.
  - Chapter 9: the cycle shapes (B11, B16).
  - Section 5.3.1: the ARM2's interrupt delay.
  - Section 6.6.7 and 6.6.8: an LDM that faults.
  - Section 13.2: the five ARM1 bugs.
  - Section 13.3: the ARM2's changes (undefined instructions with a failing condition skipped, register-shifted offsets removed, two more FIQ registers, LDM of the user registers).
- **Wilson 1988.** The AES's ARM runs at the crystal divided by 6 and by 3.
- **ClockSp posts.** ClockSp 2.01 on two other AESes: 35.68 and 35.73.

### (b) The real-AES testing

One real AES was tested four times: on 15 November, 2 December and 3 December 2026 (AESTIER9), and a last time, also on 3 December, with its memory card out (AESTIER10, B7). It had 4 MB fitted, apart from that last run, Executive Brazil -.005, and a BBC Master 128 as its host. The ROM was read from the board. Each program is named by its test number.

We are very grateful to Stardot member ianSmalls, who let us run the first batch of tests on his AES and then ran the follow-up tests himself.

- **Test 2, timed loops.** MOV, a failed condition, B, LDR, STR and STM loops took SW p.32's times, to a centisecond, with refresh counted. The register-shift loop took 9 ticks, not 6 (B12). LDM of 4, 8 and 12 registers took 3n + 9 ticks (B11). Every loop fits 9 ticks of refresh every 192 (B13).
- **Test 3, memory timing.** A ROM load loop took 76 cs and a Tube load loop 38 cs, where each would take 25 cs at RAM speed. Both fit the ROM and Tube waits to within half a tick, and the Tube fits no wait for the host's clock (B15). The Tube answered at `&1000000`.
- **Test 4, the memory map.** RAM repeated at 4, 8 and 12 MB, not at 1 or 2 MB; the ROM read the same in every 16 KB block; nothing aborted.
- **Tests 4b and 25, the read at `&2000000`.** Byte and word reads each gave the word two after the load, or its byte, with no abort (B8).
- **Test 5, the shifter.** Q1: RRX's carry. Q2: a shift by 0 keeps the carry, and ROR's carry above 31 (B9). Q4: the register-shifted LDR ran, one S cycle more. Part 1: six forms with bit 7 set did not trap (B3).
- **Test 7, address exceptions.** R14 held the instruction + 8; LDM and STM checked only their first address; a faulting LDR or STR left its base alone.
- **Test 8, undefined instructions.** They trapped, one with a failing condition too.
- **Test 9, checksums.** Its checksums fit only Part 1's ROR rule.
- **Test 10, R15.** R15 read 12 ahead after a register shift, and STR and STM stored it 12 ahead.
- **Tests 11 and 26, modes and banks.** Reads just after a mode change gave the OR of both banks' R13, kept in the new bank; a write went to the new bank only (B6). `LDM ...^` loaded the current mode's registers (B4). `LDMFD R13!,{PC}^` wrote back to SVC R13, three times alike (B5).
- **Tests 13, 17 and 22, the block break.** The same loop cost the same in all four banks. An LDM across a block cost 3 ticks more, and a fetch after an internal cycle at a block's end did not (B14).
- **Test 15, the start-up snapshot.** Recorded but not read, and it will not be: what RAM holds at power-on differs between boards and between power-ons, so it would settle nothing (B10).
- **Test 18, the undefined-instruction entry.** The trap cost 20.3 ticks more than a call, against 21 for 2S + 1N (B16).
- **Test 19, the Tube.** Flags, IRQ wiring and resets as for the other second processors. The first host read after a reset gave `&FF` on 15 November and `&00` on 2 December; four other first reads gave the parasite's last byte (B19).
- **Tests 20 and 22, cycle shapes.** A register shift costs the same at every amount, and the fetch after it is N (B12). An LDM ends with an I cycle (B11).
- **Tests 21, 28 and 29, the one-register LDM.** One S cycle more than (n+1)S + 1N, with and without writeback and with the PC. Two registers, and an STM of one, cost as the manuals say. A Tak program whose every call returns by an LDM of one register cost 3 ticks a call more (B11).
- **Test 23, ten-second loops.** Three loops fit 9 ticks of refresh in 192 to 0.07%. The undefined-instruction loop, which enters by an `LDR PC` at the vector, ran 1.6% faster: there each refresh cost 6 ticks (B13).
- **Test 24, ROR by 64 and up.** Bit 31 at every multiple of 32, 0 at every other amount (B9).
- **Test 30 (3 Dec), unaligned words.** Loads at the four offsets gave the word rotated, the addressed byte in bits 0-7; stores at offsets 1 and 2 stored the whole word at the aligned address (B1).
- **Test 31 (3 Dec), writes to region 10.** A word and a byte were lost; RAM's repeat was untouched (B8).
- **Test 32 (3 Dec), the register-shifted jump.** A ten-second loop read 1048, not 1032: a refresh is held after a register shift's I cycle (B13).
- **Test 33 (3 Dec), address exceptions.** A store wrote nothing. An LDM whose first address faulted loaded no register, and its base was written back in 32 bits.
- **Test 34 (3 Dec), the second cycle after a mode change.** Rm, and Rn of a register shift, read the new bank alone (B6).
- **Test 35 (3 Dec), the Tube.** A read at `&1800000` gave the latest fetch's byte, `&A5`. A word read of status register 1 gave `&E38BB007`: the register's byte, and the latest fetch above it (B2, B17).
- **Tests 36 and 37, 2 MB with the card out.** A read of a missing bank gave the word two after the load, or its byte; a write there was lost. Banks 0 and 1 repeated at 4, 8 and 12 MB up, and nothing answered at 2, 3, 6 or 7 MB up (B7).
- **Not tested:** the FIQ bank.

**The ClockSp arithmetic.** The three ClockSp 2.01 readings of section 1.7, the real AES's own 35.71 and the forum posts' 35.68 and 35.73, agree to 0.1%, and their mean is 35.707.
- AESulator 2.2.0 to 2.3.1 score 35.72, 0.04% above the board's own run. Up to 2.1.0 AESulator scored 35.83, 0.34% above.
- Worked back from the printed scores, ClockSp's eight sub-test times add up to 1737 cs on the real AES, 1735 cs on AESulator now, and 1727 cs up to 2.1.0.
- Six of the eight lines print the board's score exactly. The Integer REPEAT and Trig/Log lines are each 1 cs faster.
- The score adds rates, so a short sub-test counts for more than a long one. Most of the change from 2.1.0 is the one-register LDM, which BASIC uses to return from its routines.

### (c) Worked out from the circuit and the Executive

From the circuit diagram and its logic equations:
- **The memory map.** A25 and A24 pick the region, and A20 and A21 the RAM bank. A2 to A4 pick the Tube register. The Tube's select covers A23 low only, and nothing is selected at `&2000000`.
- **A missing RAM bank.** The main board drives all four RAM bank selects, but its own RAM uses two; the card answers the other two. So with no card nothing answers (B7).
- **The Tube's data.** The Tube is on the low eight data lines, so a word read leaves three bytes undriven.
- **Refresh.** The counter is clocked at the crystal divided by 3 and asks every 64 of its clocks, which is 192 ticks. The equation on the diagram and the one printed in HW 5.1.2 differ (B13). HW p.36's five clocks through a refresh, three more than an N cycle, give 9 ticks.
- **The block break, and when a refresh may start.** HW 5.1.4's equations, read literally (B14).
- **The waits.** 8 logic clocks for the ROM and 2 for the Tube, and only RAM has a fast sequential path (B15).
- **The host's clock** goes only to the Tube chip (HW 5.3).
- **Interrupts and reset.** PIRQ is wired to IRQ and PNMI to FIQ. The host's reset reaches the ARM through an inverter, as a level (B18).

From the Executive's source (Kernel, Middle, Super1) and the ROM's own bytes:
- **Start-up.** RAM is sized from `&1000` upwards. The banners, versions and dates are read from each image's own bytes.
- **Mode changes.** The Executive's code puts a no-op after a mode change before any read (B6).
- **The Tube.** The Executive makes only byte accesses to the Tube.

From AESulator's own code (the `abort` setting): an LDM of one register makes one access, to its own address, and an internal cycle makes no access. So neither abort bug can be triggered. `strict` is AESulator's own rule and copies no hardware.

### (d) What is assumed

- Every ARM1 has the same quirks, so a difference between the 1985 and 1986 manuals is a difference between documents, not chips.
- The Tube chip is the same part, and behaves the same, as in the other second processors (B19).
- A ROM or Tube cycle is an N cycle plus its wait, and a code fetch from the ROM or a write to the Tube costs the same as a load (B15).
- The defaults where no measurement or document decides:
  - B10: RAM cleared;
  - B11: the LDM's shape;
  - B13: the two refresh figures as worked out;
  - B16: the entries as an SWI;
  - B18: the reset held as a level.
- That the bus keeps its last word is itself inferred from what the board read (B2, B8, B17).

## Part 4: sources

| Short name | Title | Part number | Issue or date | Where it is online |
|---|---|---|---|---|
| SW | Acorn, ARM Software Reference Manual | 0448,007 | 1986 | <https://chrisacorns.computinghistory.org.uk/docs/Acorn/OEM/OEM.html> (`AcornOEM_ARMSoftwareRM.pdf`) |
| SW85 | Acorn, ARM CPU Software Manual Version 1.00 | not recorded | Issue 1.00, October 1985 | <https://gtoal.com/acorn/arm/> (`ARM_CPU_Software_Manual_Version_1.0.pdf`) |
| HW | Acorn, ARM Hardware Reference Manual, with the circuit diagram | 0448,006 | Issue 1.0, 4 August 1986 | <https://chrisacorns.computinghistory.org.uk/docs/Acorn/OEM/OEM.html> (`AcornOEM_ARMHardwareRM.pdf`); the clearer circuit diagram is in the copy at <https://acorn.huininga.nl/pub/docs/manuals/Acorn/ARM%20Evaluation%20System/> (`ARM Evaluation System - ARM Hardware Reference Manual.pdf`) |
| DS87 | Acorn, ARM datasheet (the ARM2); chapter 9 "Instruction Cycle Operations", chapter 13 "Compatibility with Prototype ARMs" | 1 85250 0360 0 | Issue 1.0, 17 March 1987 | <https://home.marutan.net/arcemdocs/> |
| Wilson 1988 | Sophie Wilson, "Some facts about the Acorn RISC Machine", comp.arch | none | 2 November 1988 | <https://groups.google.com/g/comp.arch/c/hPsDLEPf2eo/m/nvJR_d7nnyYJ> |
| Chase 1988 | David Chase, a post to comp.arch in the thread "RISC vs CISC", written from a 1985 ARM manual: the clock divided by 3 for S cycles and by 6 for N cycles, the 25 registers, no multiply | none | 31 October 1988 | <https://groups.google.com/g/comp.arch/c/9R3sa6pmWgY/m/R3wr63pFSycJ> |
| The Executive | The Executive's source (Kernel, Middle, Super1) and the ROM's own bytes | none | Executive 1.00 | Source: <https://gtoal.com/acorn/arm/Kernel/>. ROM: <https://acorn.huininga.nl/pub/roms/Acorn/ARM%20Evaluation%20Kit%20Second%20Processor/> (`ARM Evaluation System 1.01.rom`) |
| ClockSp posts | Two forum posts of ClockSp 2.01 on real AESes: a photograph of the screen (35.68), and a table of results (35.73) | none | none recorded | <https://stardot.org.uk/forums/viewtopic.php?p=128579#p128579>; <https://stardot.org.uk/forums/viewtopic.php?p=147162#p147162> |
