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
# fault-list.py, the list of faults
# version 2.3.2, 19 December 2026.

# The faults for tools/fault-check.py. Each is (name, exact text, text to put in its place),
# in acorn-aes-coprocessor/ArmCore.cpp, or (file, name, exact text, new text) for another file. Only the
# first match is changed. The text must match exactly once, unless a number after the new text gives
# another count (fault 108). If the code changes and a count is wrong, the run stops before planting
# anything: lengthen that entry's text, never drop it silently.
# Faults 1-52 were the first written, in the old repository. Faults 53-66 are the ones from the first 24-fault
# check (31 Oct 2026) that the 52 did not already include. Keep the numbers stable: add at the end.
# Faults 67-86 are for AesMemory and AesTiming; 87-95 for abort strict; 96 on came later.
# The old fault 85, a block break on ROM, was dropped with the code it changed (USER, 31 Oct 2026), so later numbers moved down by one.
# The old fault 141, enc_b_rd WritesRd ignores R15, was dropped with the switch the real AES decided (step 5.6a, 17 Nov 2026), so
# 142 to 149 became 141 to 148. With it went three faults left only in code those switches needed: the old 101,
# Card from bank 1, and 102, No card place (the card place served only time.ram_bank), and 140, Passing undefined
# skipped under the skip alternative (reachable only under cpu.undef_failed_cond Skipped). So 141 to 148 are now 138 to 145.
# The old faults 73 and 74, on abort empty, were dropped with it (USER, 5 Nov 2026), so later numbers moved down by two.
# Faults 140-144 are for the new tests from the ARM1-versus-ARM2 audit.
# Faults 92, 94 and 95 were rewritten on 4 Nov 2026 for the new abort strict rule (USER: checking from the
# first user-mode access, lax again at every reset); their old text was gone with the latch rule. 147-151 are new for it.
# Faults 114 and 145 were rewritten in step 4.5 (19 Nov 2026): steps 4.4a and 4.4b had changed their text. Fault 118
# was given its indent then, so it hits the run loop again, not step 4.4a's step (fault 151).
# Faults 152-162 are for the board's corrections in 2.2.0 (step 14.8). Faults 82, 84, 95 and 98 were restated then on
# the lines that step moved in AesTiming.cpp; each plants the same fault as before.
# The old faults 75, Region 10 abort on writes too, 97, Internal ignores a tied SEQ, and 105, Region 10 abort ignores off,
# were dropped when region10.read and time.links became plain code (step 14.11, 3 Dec 2026): each was reachable only
# under an alternative those switches had. So did the old 159, Mode change under or-kept-in-new keeps the old bank all
# instruction: once cpu.mode_delay was plain code it was the same fault as 5. So 76 to 96 moved down by one, 98 to 104
# by two, 106 to 158 by three, and 160 to 162 by four. Faults 4, 5, 7, 21, 38, 83, 94, 96, 135, 149, 150, 155 and 156
# to 158 (new numbers) were restated then on the lines the change left; each plants the same fault as before, but 38
# now on STM^, the only user-bank writeback left.
# The old faults 31, Wrapped STRB writes a word, and 106 and 107, Tube Undefined ignored on writes and on reads, were dropped
# in step 17.7 (8 Dec 2026): each lived only in code that went when cpu.word_unaligned and tube.width became plain code
# (step 17.1). So 32 to 105 moved down by one and 108 to 158 by three. Faults 39, 73, 104, 133 and 155 (new numbers; the
# old 40, 74, 105, 136 and 158) were restated then on the lines step 17.1 left; each plants the same fault as before.
# Fault 65 (66 before step 17.7) is expected to show MISSED: step() cannot restart while the reset line is held, so it changes nothing.
# Faults 38 and 74 are expected to show MISSED too, from step 17.1 and 17.3 on (found in step 17.7's run, 8 Dec 2026): each
# now plants a change no program can see. 38, LDM fault loads the PC: R15 is the last register an LDM loads, and it lands
# only when nothing faulted, so a faulting LDM never has a PC to load. 74, Absent write kept: the write lands in the
# emulator's RAM array beyond the fitted 2 MB, but a read there gives the bus's last word, and nothing else reads that part
# of the array. Fault 39 is a real gap, not such a case: with abort strict (an emulator aid, not hardware), an LDM with
# writeback whose base, early in its list, lands before a data abort keeps the loaded base; no test does that yet.

F=[
("FIQ R10 not banked","{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 15, 16,","{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 16,"),
("IRQ R13 shares SVC slot","10, 11, 12, 20, 21}","10, 11, 12, 22, 21}"),
("User mode can change I,F,mode","old_mode == kUser ? kUserPsr : kAllPsr","kAllPsr"),
("Delay: reads see new bank","    first_cycle_bank_ = bank_;\n    bank_ = kBank[r15_ & 3];\n    or_kept","    bank_ = kBank[r15_ & 3];\n    first_cycle_bank_ = bank_;\n    or_kept"),
("Delay: writes stay in old bank (the old default)","    first_cycle_bank_ = bank_;\n    bank_ = kBank[r15_ & 3];\n    or_kept","    first_cycle_bank_ = bank_;\n    or_kept"),
("Delay never ends after one instruction","    if (mode_just_changed_) {\n        mode_just_changed_ = false;\n    } else {\n        use_banks_of_current_mode();\n    }","    mode_just_changed_ = false;"),
("Delay also applies across a jump","    if (jumping) {\n        mode_just_changed_ = false;","    if (false) {\n        mode_just_changed_ = false;"),
("Rm read in first cycle on register shift","v = by_reg ? reg(rm) : first_cycle_reg(rm);","v = first_cycle_reg(rm);"),
("Undefined R14 +8","void ArmCore::undefined() { enter(kVecUndefined, kSvc, false, pc_from_instruction(4));","void ArmCore::undefined() { enter(kVecUndefined, kSvc, false, pc_from_instruction(8));"),
("SWI R14 +8","enter(kVecSwi, kSvc, false, pc_from_instruction(4));","enter(kVecSwi, kSvc, false, pc_from_instruction(8));"),
("FIQ R14 +8","enter(kVecFiq, kFiq, true, pc_from_instruction(4));","enter(kVecFiq, kFiq, true, pc_from_instruction(8));"),
("IRQ entry also masks FIQ","enter(kVecIrq, kIrq, false,","enter(kVecIrq, kIrq, true,"),
("Data abort R14 +4 (step)","enter(kVecDataAbort, kSvc, false, pc_from_instruction(8));  // DOC, SW p.29: \"subtract 8\".","enter(kVecDataAbort, kSvc, false, pc_from_instruction(4));"),
("Prefetch abort R14 +8","enter(kVecPrefetchAbort, kSvc, false, pc_from_instruction(4));","enter(kVecPrefetchAbort, kSvc, false, pc_from_instruction(8));"),
("RRX carry bit 0 only by default","carry = bit(v, 0) || bit(v, 31);","carry = bit(v, 0);"),
("LSL immediate carry off by one","carry = n < 32 ? bit(v, 32 - n) : (n == 32 && bit(v, 0));","carry = n < 32 ? bit(v, by_reg ? 32 - n : 31 - n) : (n == 32 && bit(v, 0));"),
("LSR by register 32 carry lost","carry = n < 32 ? bit(v, n - 1) : (n == 32 && bit(v, 31));","carry = n < 32 ? bit(v, n - 1) : (!by_reg && bit(v, 31));"),
("LSL by register 32 carry lost","carry = n < 32 ? bit(v, 32 - n) : (n == 32 && bit(v, 0));","carry = n < 32 ? bit(v, 32 - n) : false;"),
("Shift register uses 9 bits","first_cycle_reg(rs)) & 0xFF;","first_cycle_reg(rs)) & 0x1FF;"),
("Rs = 0 clears carry by default","test 5, Q2\n            // (docs/arm1-and-aes.md, Part 3(b)).\n            return v;","test 5, Q2\n            // (docs/arm1-and-aes.md, Part 3(b)).\n            carry = false;\n            return v;"),
("ROR above 31 carry 0 at multiples of 32","                carry = r == 0 && bit(v, 31);","                carry = false;"),
("Immediate carry taken without rotate","if (rot != 0) shifter_c = bit(op2, 31);","shifter_c = bit(op2, 31);"),
("R15 as Rn carries PSR","if (rn == 15) return pc_from_instruction(by_reg ? 12 : 8);","if (rn == 15) return r15_from_instruction(by_reg ? 12 : 8);"),
("R15 as Rm loses PSR","v = r15_from_instruction(by_reg ? 12 : 8);","v = pc_from_instruction(by_reg ? 12 : 8);"),
("R15 as Rs carries PSR","(rs == 15 ? pc_from_instruction(8)","(rs == 15 ? r15_from_instruction(8)"),
("TEQP also jumps","            write_psr(result, false);\n            return;","            write_psr(result, false);\n            set_pc(result); refill_pipeline();\n            return;"),
("S clear still writes PSR","if (set) write_psr(result, true);","write_psr(result, true);"),
("LDR to R15 changes PSR","set_pc(value);  // DOC, SW p.21: never the PSR.","r15_ = value;"),
("STR R15 ignores switch, +8","r15_from_instruction(12) : reg(rd)","r15_from_instruction(8) : reg(rd)"),
("STM R15 ignores switch, +8","value = r15_from_instruction(12);","value = r15_from_instruction(8);"),
("Post-index does not write back","!pre || wb_bit","wb_bit"),
("Address check uses the base","test 7\n    // (docs/arm1-and-aes.md, Part 3(b)).\n    if (address & kBadAddress) {","test 7\n    // (docs/arm1-and-aes.md, Part 3(b)).\n    if (base & kBadAddress) {"),
("LDR fault writes base back","        // test 7 (docs/arm1-and-aes.md, Part 3(b)).\n        enter(","        // test 7 (docs/arm1-and-aes.md, Part 3(b)).\n        if (writeback && rn != 15) reg(rn) = moved;\n        enter("),
("STM base written after all transfers","            if (first && writeback) write_back(new_base);\n            first = false;\n        }\n        next_fetch_sequential_ = false;","            first = false;\n        }\n        if (writeback) write_back(new_base);\n        next_fetch_sequential_ = false;"),
("Block start address inverted","lowest + (pre == up ? 4 : 0)","lowest + (pre != up ? 4 : 0)"),
("STM ^ ignores user bank","value = user_bank ? regs_[kBank[kUser][i]] : reg(i);","value = reg(i);"),
("STM^ writeback to the current bank","(user_bank ? regs_[kBank[kUser][rn]] : reg(rn)) = value;","(false ? regs_[kBank[kUser][rn]] : reg(rn)) = value;"),
("LDM fault loads the PC","if (r15_loaded && !faulted) {","if (r15_loaded) {"),
("LDM fault leaves base as loaded","            if (writeback) {\n                write_back(new_base);\n            } else {\n                reg(rn) = base;\n            }","            if (!writeback) {\n                reg(rn) = base;\n            }"),
("Alternative does not restore base","                reg(rn) = base;\n            }\n        }\n\n        // DOC, SW p.40","            }\n        }\n\n        // DOC, SW p.40"),
("LDM alternative: previous load not lost","                if (waiting >= 0) land(waiting, waiting_value);\n                waiting = i;\n                waiting_value = value;","                land(i, value);"),
("LDR ends with N fetch","next_fetch_sequential_ = load;","next_fetch_sequential_ = false;"),
("STM ends with S fetch","next_fetch_sequential_ = false;  // DOC, SW p.32: the 2 N of STM.","next_fetch_sequential_ = true;"),
("Refill starts with S","    next_fetch_sequential_ = false;\n    fetch_next_word();\n    fetch_next_word();","    fetch_next_word();\n    fetch_next_word();"),
("Exceptions always mask FIQ","kI | (mask_fiq ? kF : 0)","kI | kF"),
("GT ignores Z","case 12: return n == v && !z;","case 12: return n == v;"),
("SBC ignores carry","case 6: b = ~op2; carry_in = old_c; break;","case 6: b = ~op2; carry_in = true; break;"),
("Logical S clears V","            set_flag(kFlagC, shifter_c);  // DOC, SW p.12: V unaffected.","            set_flag(kFlagC, shifter_c); set_flag(kFlagV, false);"),
("BL drops PSR from R14","reg(14) = r15_from_instruction(4);","reg(14) = pc_from_instruction(4);"),
("R15 as block base loses PSR","rn == 15 ? r15_from_instruction(8) : first_cycle_reg(rn)","rn == 15 ? pc_from_instruction(8) : first_cycle_reg(rn)"),
("Reset leaves FIQ unmasked","enter(kVecReset, kSvc, true,","enter(kVecReset, kSvc, false,"),
("V from bit 30","set_flag(kFlagV, bit((a ^ result) & (b ^ result), 31));","set_flag(kFlagV, bit((a ^ result) & (b ^ result), 30));"),
("LSL #0 treated as a shift","if (type == 0) return v;","if (false) return v;"),
("LSR and ASR by 0 mean 31","n = 32;  // DOC","n = 31;  // DOC"),
("STR ends with S fetch","next_fetch_sequential_ = load;","next_fetch_sequential_ = true;"),
("Block start ignores up","lowest + (pre == up ? 4 : 0)","lowest + (pre ? 4 : 0)"),
("Register shift has no extra cycle","            bus_.internal(pc_from_instruction(12));  // DOC, SW p.14: one extra cycle.","            (void)0;  // DOC, SW p.14: one extra cycle."),
("Exception R14 drops PSR","(r15_ & ~kPcMask) | (link_pc & kPcMask);","(link_pc & kPcMask);"),
("FIQ ignores the F mask","if (fiq_line_ && !(r15_ & kF))","if (fiq_line_)"),
("Immediate rotate never sets carry","if (rot != 0) shifter_c = bit(op2, 31);","if (false) shifter_c = bit(op2, 31);"),
("LDM fault skips the base handling","if (faulted && rn != 15) {","if (false) {"),
("CMN not a compare","const bool is_compare = op >= 8 && op <= 11;","const bool is_compare = op >= 8 && op <= 10;"),
("ADC ignores carry","case 5: carry_in = old_c; break;","case 5: carry_in = false; break;"),
("Shift register not masked to 8 bits","first_cycle_reg(rs)) & 0xFF;","first_cycle_reg(rs));"),
("Reset restarts on assert, not release","if (reset_line_ && !active) restart_pending_ = true;","if (active) restart_pending_ = true;"),
('AesMemory.cpp','Latch never cleared by a write','        boot_latch_ = false;\n','        ;\n'),
('AesMemory.cpp','First write stays out of RAM','return boot_latch_ && !for_write ? rom_target(addr) : ram_target(addr);','return boot_latch_ ? rom_target(addr) : ram_target(addr);'),
('AesMemory.cpp','Reset leaves the latch','void AesMemory::power_on() {','void AesMemory::power_on() {\n    return;'),
('AesMemory.cpp','A22 decoded','const uint32_t offset = addr & (4 * kMb - 1);','const uint32_t offset = addr & (8 * kMb - 1);'),
('AesMemory.cpp','Bank test off by one bank','if (offset < fitted_bytes_) return {Kind::Ram, offset, true};','if (offset <= fitted_bytes_) return {Kind::Ram, offset, true};'),
('AesMemory.cpp','ROM no repeat by default','(addr & kRegion) & (kRomBytes - 1), true}','addr & kRegion, (addr & kRegion) < kRomBytes}'),
('AesMemory.cpp','Tube select wrong bits','return (addr >> 2) & 7; }','return (addr >> 1) & 7; }'),
('AesMemory.cpp','Upper Tube half selected','return {Kind::Tube, addr, !(addr & kUpperHalf)};','return {Kind::Tube, addr, true};'),
('AesMemory.cpp','Absent write kept','} else if (target.kind == Kind::Ram && target.fitted) {\n        // ram.absent_write','} else if (target.kind == Kind::Ram) {\n        // ram.absent_write'),
('AesMemory.cpp','ROM write suspect dropped','    if (target.kind == Kind::Rom) suspect();\n',''),
('AesMemory.cpp','Words big-endian','return bytes[at] | bytes[at + 1] << 8 | bytes[at + 2] << 16 | uint32_t(bytes[at + 3]) << 24;','return bytes[at + 3] | bytes[at + 2] << 8 | bytes[at + 1] << 16 | uint32_t(bytes[at]) << 24;'),
('AesTiming.cpp','S costs 2','const int kS = 3, kN = 6;','const int kS = 2, kN = 6;'),
('AesTiming.cpp','PAL clock 2 ticks','const int kPalClock = 3;','const int kPalClock = 2;'),
('AesTiming.cpp','Refresh any cycle','if (refresh_can_start && ticks_ >= next_refresh_)','if (ticks_ >= next_refresh_)'),
('AesTiming.cpp','Refresh period restarts','while (next_refresh_ <= ticks_) next_refresh_ += opt_.time_refresh_period;\n        under_internal_ = false;','next_refresh_ = ticks_ + opt_.time_refresh_period;\n        under_internal_ = false;'),
('AesTiming.cpp','Block size 16 words','(last_addr_ & kBlockWordBits) == kBlockWordBits;','(last_addr_ & 0x3C) == 0x3C;'),
('AesTiming.cpp','Internal blocks refresh','const bool can_start = !is_ram(place) || block_end;','const bool can_start = false;'),
('AesMemory.cpp','Strict: RAM repeats allowed','const bool in_ram = addr < fitted_bytes_;','const bool in_ram = addr < 0x1000000;'),
('AesMemory.cpp','Strict: one byte too many of RAM','const bool in_ram = addr < fitted_bytes_;','const bool in_ram = addr <= fitted_bytes_;'),
('AesMemory.cpp','Strict: Tube repeats allowed','addr < kTube + kTubeBytes;','addr < kTube + 2 * kTubeBytes;'),
('AesMemory.cpp','Strict: ROM repeats allowed','addr < kRom + kRomBytes;','addr <= kRom + 0xFFFFFF;'),
('AesMemory.cpp','Strict: region 10 allowed','return !in_ram && !in_tube_regs && !in_rom;','return !in_ram && !in_tube_regs && !in_rom && (addr >> 24) != 2;'),
('AesMemory.cpp','Strict ignores the setting','if (user_mode && opt_.abort == AesOptions::MachineAbort::Strict) strict_on_ = true;','if (user_mode) strict_on_ = true;'),
('AesMemory.cpp','Strict never raises ABORT','    if (target.kind == Kind::Empty) abort_line = true;\n',''),
('AesMemory.cpp','Strict on from reset, before user mode','    strict_on_ = false;\n','    strict_on_ = opt_.abort == AesOptions::MachineAbort::Strict;\n'),
('AesMemory.cpp','Strict checks only while in user mode','if (strict_on_ && outside_strict_map(addr)) {','if (strict_on_ && user_mode && outside_strict_map(addr)) {'),
('AesTiming.cpp','Sequential ROM and Tube get S','int cost = (ram && seq && !breaks) ? kS : kN;','int cost = (seq && !breaks) ? kS : kN;'),
('AesTiming.cpp','Internal in RAM always starts refresh','const bool can_start = !is_ram(place) || block_end;','const bool can_start = true;'),
('AesTiming.cpp','Internal block end at the wrong word','(addr & kBlockWordBits) == kBlockWordBits','(addr & kBlockWordBits) == 0'),
('AesTiming.cpp','Internal treated as RAM everywhere','const bool can_start = !is_ram(place) || block_end;','const bool can_start = block_end;'),
('AesMemory.cpp','No ROM wait under the latch','if (boot_latch_ && !(addr & kA24)) return Place::Rom;',''),
('AesMemory.cpp','Latch wait region 00 only','if (boot_latch_ && !(addr & kA24)) return Place::Rom;','if (boot_latch_ && (addr & kAddress) >> 24 == 0) return Place::Rom;'),
('AesMemory.cpp','Region 10 timed as RAM','    return Place::Nothing;\n','    return Place::Ram;\n'),
('AesMemory.cpp','Tube timed as ROM','return Place::Tube;','return Place::Rom;'),
('AesMemory.cpp','ROM timed as nothing','if (target.kind == Kind::Rom) return Place::Rom;\n',''),
('AesMemory.cpp','Internal drops the address','timing_.internal_cycle(place_of(decode(addr, false), addr), addr);','timing_.internal_cycle(AesTiming::Place::Ram, 0);'),
('AesMemory.cpp','access.check abort ignores off','if (opt_.access_check == AesOptions::MachineCheck::Abort && !abort_tied()) abort_line = true;','if (opt_.access_check == AesOptions::MachineCheck::Abort) abort_line = true;'),
('AesMemory.cpp','Tube byte ignores the lane','return (word >> (8 * (target.offset & 3))) & 0xFF;\n}\n\n// boot.latch','return word & 0xFF;\n}\n\n// boot.latch'),
('AesMemory.cpp','Tube lanes read 0','(last_bus_ & ~0xFFu) |','',2),
('AesMemory.cpp','Last bus misses writes','    last_bus_ = value;\n}\n','}\n'),
('AesMemory.cpp','Last bus byte on one lane','last_bus_ = value * 0x01010101u;','last_bus_ = value;'),
('AesMemory.cpp','Last bus misses Tube and byte reads','    last_bus_ = word;\n',''),
('beebium/AesTube.cpp','Pause does not stop the ARM','    if (paused_) {\n        held_by_prst();\n        return;\n    }\n',''),
('beebium/AesTube.cpp','P never holds','return active && opt_.tube_prst_level == AesOptions::TubePrstLevel::Holds;','return false;'),
('beebium/AesTube.cpp','Restart leaves the latch clear','    memory_.reset();\n    core_.set_reset(false);','    core_.set_reset(false);'),
('beebium/AesTube.cpp','Reset keeps the time base','    clock_.rebase();\n',''),
('beebium/AesTube.cpp','IRQ wired to PNMI','        core_.set_irq(ula_.pirq());','        core_.set_irq(ula_.pnmi_level());'),
('beebium/AesTube.cpp','FIQ not wired','        core_.set_fiq(ula_.pnmi_level());\n',''),
('beebium/AesTube.cpp','Tube instructions never wait','if (!core_.interrupt_will_be_taken() && must_wait_for_tube()) break;',''),
('beebium/AesTube.cpp','Interrupts wait as well','if (!core_.interrupt_will_be_taken() && must_wait_for_tube()) break;','if (must_wait_for_tube()) break;'),
('beebium/AesTube.cpp','Register offset forgotten','    if (single && (top & 2)) return true;  // A register offset could reach anywhere.\n',''),
('beebium/AesTube.cpp','Nine ticks a host cycle','kTicksPerHostCycle{uint32_t(kHostCycle), 1}','kTicksPerHostCycle{uint32_t(kHostCycle - 1), 1}'),
('beebium/AesTube.cpp','Block priced as one word','fetch + words * word + kS','fetch + word + kS'),
('beebium/AesTube.cpp','Limit back to generous','return cost + (1 + cost / opt_.time_refresh_period) * opt_.time_refresh_cost;','return 117;'),
('AesOptions.cpp','ram takes any size','{"2", 2}, {"4", 4}','{"1", 1}, {"2", 2}, {"3", 3}, {"4", 4}'),
('AesOptions.cpp','Numbers below their limit accepted','value < low || ',''),
('AesOptions.cpp','Numbers above their limit accepted',' || value > high',''),
('AesOptions.cpp','A row reaches the wrong field','FIELD(time_tube_wait)','FIELD(time_rom_wait)'),
('beebium/AesTube.cpp','Last cycle left out of the price','fetch + words * word + kS','fetch + words * word'),
('beebium/AesTube.cpp','Register shift left out of the price','tube_instruction_cost(at, words) + shift','tube_instruction_cost(at, words)'),
('beebium/AesTube.cpp','Reach below the Tube dropped','return in_tube(base) || in_tube(base - kLoadOffsetReach) || in_tube(base + kLoadOffsetReach);','return in_tube(base) || in_tube(base - kLoadOffsetReach);'),
('beebium/AesTube.cpp','Reach above the Tube dropped','return in_tube(base) || in_tube(base - kLoadOffsetReach) || in_tube(base + kLoadOffsetReach);','return in_tube(base) || in_tube(base + kLoadOffsetReach);'),
('beebium/AesTube.cpp','R15 base taken as the instruction','rn == 15 ? at + 8 :','rn == 15 ? at :'),
('beebium/AesTube.cpp','ARM stops short of the time due','while (timing_.ticks() < ticks_due_) {','while (timing_.ticks() + 50 < ticks_due_) {'),
# Faults 140-144: the ARM1-versus-ARM2 audit (3 Nov 2026).
("FIQ banks R8 and R9, as the ARM2","{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 15, 16, 17, 18, 19}","{0, 1, 2, 3, 4, 5, 6, 7, 20, 21, 15, 16, 17, 18, 19}"),
("MRC and MCR taken as SWI","const bool is_undefined = top >= 0xC && top != 0xF;","const bool is_undefined = top >= 0xC && top != 0xF && !(top == 0xE && bit(ir, 4));"),
("MUL encoding multiplies, as the ARM2","        by_reg = bit(ir, 4);\n","        by_reg = bit(ir, 4);\n        if (by_reg && bit(ir, 7) && ((ir >> 5) & 3) == 0 && (ir & 0x0FC00000) == 0) { reg(rn) = reg(ir & 15) * reg((ir >> 8) & 15); return; }\n"),
# Faults 145-146: the OSBGET and OSBPUT reply bytes. They are caught by the server tests test_bget_reply_bytes and
# test_bput_reply_is_7f; tools/fault-check.py runs only the headless tests, so it may show them MISSED.
('AesMemory.cpp','R2 data reads lose bit 7','(last_bus_ & ~0xFFu) | tube_.read(tube_register(addr));','(last_bus_ & ~0xFFu) | (tube_.read(tube_register(addr)) & (tube_register(addr) == 3 ? 0x7F : 0xFF));'),
('AesMemory.cpp','R2 data byte writes of &80 up lose bit 0','if (target.fitted) tube_.write(tube_register(addr), value);','if (target.fitted) tube_.write(tube_register(addr), tube_register(addr) == 3 && value >= 0x80 ? uint8_t(value & 0xFE) : value);'),
# Faults 147-151: abort strict from the first user-mode access (USER, 4 Nov 2026).
('AesMemory.cpp','Reset leaves strict on','    strict_on_ = false;\n',''),
('AesMemory.cpp','Strict never starts','strict_on_ = true;','strict_on_ = false;'),
('Exception entry leaves user_mode set','void ArmCore::use_banks_of_current_mode() {\n    bus_.user_mode = (r15_ & 3) == kUser;','void ArmCore::use_banks_of_current_mode() {'),
('TEQP into user mode seen an instruction late','    r15_ = (r15_ & ~mask) | (value & mask);\n    bus_.user_mode = (r15_ & 3) == kUser;','    r15_ = (r15_ & ~mask) | (value & mask);'),
('LDRT sets user_mode','const uint32_t value = is_byte ? bus_.read_byte(bus_address, false)','bus_.user_mode = bus_.user_mode || (!pre && wb_bit); const uint32_t value = is_byte ? bus_.read_byte(bus_address, false)'),
# Faults 146-151: the debugger (step 4.5, 19 Nov 2026; the four kinds the owner chose, plus 151 from fault 118):
# a step's ticks and sequence, P ending in a pause, a breakpoint off by one, a watchpoint cut to 16 bits.
('beebium/AesTube.cpp','Step returns one tick too many','return timing_.ticks() - before;','return timing_.ticks() - before + 1;'),
('beebium/AesTube.cpp','Step not counted in the sequence','    core_.step();\n    instructions_++;\n    return timing_.ticks() - before;','    core_.step();\n    return timing_.ticks() - before;'),
('beebium/AesTube.cpp','P ending in a pause does not restart','    if (paused_) {\n        held_by_prst();\n        return;\n    }\n','    if (paused_) return;\n'),
('beebium/AesTube.cpp','Breakpoint asked one instruction early','stops_->before_instruction(((core_.r15() & ArmCore::kPcMask) - 8)','stops_->before_instruction(((core_.r15() & ArmCore::kPcMask) - 4)'),
('beebium/AesDebug.cpp','Watchpoint address cut to 16 bits','const uint32_t at = addr + uint32_t(i);','const uint32_t at = (addr + uint32_t(i)) & 0xFFFF;'),
('beebium/AesTube.cpp','Step: IRQ wired to PNMI','    core_.set_irq(ula_.pirq());\n    core_.set_fiq(ula_.pnmi_level());\n    core_.step();','    core_.set_irq(ula_.pnmi_level());\n    core_.set_fiq(ula_.pnmi_level());\n    core_.step();'),
# Faults 152-161: the board's corrections in 2.2.0 (step 14.8, 2 Dec 2026), each caught by its new unit test.
("LDM of one register costs no more","        if (count == 1) {","        if (count == 0) {"),
("Every LDM costs one S more","        if (count == 1) {","        if (count >= 1) {"),
('AesTiming.cpp','Refresh under an internal cycle nets 9','opt_.time_refresh_cost > kPalClock ? opt_.time_refresh_cost - kPalClock : 0','opt_.time_refresh_cost'),
('AesTiming.cpp','Refresh under an internal cycle nets 6 before an S cycle too','const bool started_under = under_internal_ && !seq;','const bool started_under = under_internal_;'),
('AesTiming.cpp','Refresh starts under every internal cycle','if (load_pc && !can_start','if (!can_start'),
("LDR into another register marked as a load into R15","        if (rd == 15) {\n            bus_.internal_load_pc","        if (true) {\n            bus_.internal_load_pc"),
("Mode change: first-cycle reads not ORed","    or_kept_in_new_ = true;","    or_kept_in_new_ = false;"),
("LDM PC^ writeback to the user bank","    const bool user_bank = privileged && psr_bit && !load;","    const bool user_bank = privileged && psr_bit && (!load || list == 0x8000);"),
("LDM^ loads the user bank, R15 not in the list","    const bool user_bank = privileged && psr_bit && !load;","    const bool user_bank = privileged && psr_bit && (!load || !bit(list, 15));"),
('AesMemory.cpp','Region 10 reads nothing','    return last_bus_;\n}','    if (target.kind == Kind::Region10) return 0xFFFFFFFFu;\n    return last_bus_;\n}'),
]
