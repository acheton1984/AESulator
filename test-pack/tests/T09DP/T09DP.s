; T09DP v1 (25 Oct 2026) - real-AES test 9: data-processing golden table
;
; What it tests (aes-notes section 14, test 9; review F03, F12):
;   The result and the flags of every data-processing opcode, over a
;   fixed set of operand-2 forms, operand values and input flags, so
;   that the emulator's ALU and barrel shifter can be checked against
;   the real ARM1 case by case. The ARM1 shifter quirks (Q1 RRX carry,
;   Q2 ROR by a register amount above 31) show up in their own blocks.
;
; How: each instruction is built in a word of this program (slot) and
; run there with Rd = R0, Rn = R1, Rm = R2, Rs = R3. Before each case
; the flags are set with TEQP R4,#0 (R4 = flags in bits 31-28, mode
; bits 0 = user, so in user mode only the flags change). After it the
; flags are read with MOVMI/ORREQ/ORRCS/ORRVS, not from R15.
;
; Enumeration (fixed; the emulator side must use the same order):
;   for form f = 0 to 43              (table "forms" below)
;    for opcode o = 0 to 15           (AND EOR SUB RSB ADD ADC SBC RSC
;                                      TST TEQ CMP CMN ORR MOV BIC MVN)
;     for S = 0, 1   (S = 0 skipped for o = 8 to 11, review F03)
;      one block:
;      for Rn value i = 0 to 5        (table "values")
;       for Rm value j = 0 to 5       (only j = 0 for forms 0 to 5,
;                                      which have no Rm)
;        for flags-in k = 0 to 3      (table "flagsin")
;          run the case; add to the block's CRC the result R0 as four
;          bytes, low byte first, then one byte NZCV (N = bit 3 ...
;          V = bit 0).
;   Instruction word = &E0000000 + o<<21 + S<<20 + Rn<<16 + form bits,
;   with the Rn field 1 (R1), or 0 for MOV and MVN, and Rd field 0.
;   R0 is set to &5A5A5A5A before each case, so TST/TEQ/CMP/CMN blocks
;   also check that R0 is left alone.
;   CRC: CRC-32 as in zip (reflected, polynomial &EDB88320, start
;   &FFFFFFFF, final inverted), one CRC per block, started afresh.
;   Overall CRC: the same CRC-32 over all block CRCs in order, each as
;   four bytes low first.
;
; Operand-2 forms (Rm = R2, Rs = R3; no form has bit 7 set with bit 4
; set, so none is in the "redundant" multiply-like space, review F03):
;   0-5   immediate #0, #&FF, #&40000000, #&80000000, #&FF000000,
;         #&C000003F (the last four use a rotation)
;   6-15  R2 LSL #0, LSL #1, LSL #31, LSR #1, LSR #32, ASR #1, ASR #32,
;         ROR #1, ROR #31, RRX
;   16-22 R2 LSL R3 with R3 = 0, 1, 31, 32, 33, 255, &101
;   23-29 R2 LSR R3, same R3 values
;   30-36 R2 ASR R3, same
;   37-43 R2 ROR R3, same (Q2: 40 is DS13's case, 40 to 42 SW p.18's)
; Values (Rn and Rm): 0, 1, &7FFFFFFF, &80000000, &FFFFFFFF, &B4C3D2E1.
; Flags in (NZCV): 0000, 1111, 0010, 1101.
; 44 forms x 28 blocks = 1232 CRCs; 157,248 cases.
;
; Expected: no prediction for the CRCs (no reference model yet). The
; emulators' CRCs are compared with the board's; a difference names
; the block. ARM1 (SW p.18) and ARM2 should differ only in blocks of
; form 15 (RRX) and forms 40 to 42 (ROR by register > 31), and only
; where S = 1 and the opcode takes the shifter's carry (AND EOR TST
; TEQ ORR MOV BIC MVN). The sample rows (below) show those cases in
; full.
;
; What it prints:
;   T09DP DPTABLE v1
;   T09 CMD, START, ADDR, EXPECT (as in T01)
;   T09 CRCCHK &CBF43926   (CRC-32 of "123456789"; must be &CBF43926)
;   T09 F=<ff> A <16 CRCs: opcodes 0-7, S=0 then S=1 for each>
;   T09 F=<ff> B <12 CRCs: opcodes 8-11 S=1, then 12-15 S=0, S=1>
;   T09 ALL &<overall CRC>
;   T09 TIME &<cs for the table, including printing it>
;   T09 S i=<instruction> n=<Rn> m=<Rm> s=<Rs> f=<flags in> r=<R0>
;       c=<flags out>   (18 sample cases, one line each)
;   T09 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack, own variables, own CRC table and the slot word
;     (all inside this program's image). Nothing below &1000 is written.
;   - Reads: own data only. No ROM, no Tube access. User mode only.
;   - Encodings: ordinary data-processing only, Rd = R0, never R15.
;     Opcodes 8 to 11 only with S = 1. No register shift with bit 7
;     set. TEQP with R4 (not R15) and mode bits 0: in user mode it sets
;     the flags only (SW 2.2.1).
;   - In B-Em, ROR by a register amount of 0 or 32 crashed T05Q2, so
;     B-Em may stop at form 37; the lines before it are kept. The real
;     board is not expected to stop.
;   - Expected run time: about 20 to 40 s, most of it printing the
;     CRC lines (MAME: TIME &7A2, about 20 s, of which the cases
;     themselves are about 3 s by instruction count, INF).

R0      RN      0
R1      RN      1
R2      RN      2
R3      RN      3
R4      RN      4
R5      RN      5
R6      RN      6
R7      RN      7
R8      RN      8
R9      RN      9
R10     RN      10
R11     RN      11
R12     RN      12
SP      RN      13
LR      RN      14
PC      RN      15

WriteC  *       &00
WriteS  *       &01
Write0  *       &02
NewLine *       &03
Word    *       &07
GetEnv  *       &10
Exit    *       &11

NFORM   *       44
NIMM    *       6                       ; forms 0-5 have no Rm
NVAL    *       6
NFLAG   *       4

; One operand-2 form: the instruction bits (bit 25 and bits 11-0) and
; the value for R3.
        MACRO
        FORM    $bits,$rs
        &       $bits, $rs
        MEND

; One sample case: form, opcode, S, Rn index, Rm index, flags index.
        MACRO
        SAMP    $f,$o,$s,$n,$m,$c
        &       $f+($o:SHL:8)+($s:SHL:12)+($n:SHL:16)+($m:SHL:20)+($c:SHL:24)
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T09DP DPTABLE v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T09 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T09 START ",0
        ALIGN
        LDRB    R0, [R6, #4]
        BL      phex
        LDRB    R0, [R6, #0]
        LDRB    R1, [R6, #1]
        ORR     R0, R0, R1, LSL #8
        LDRB    R1, [R6, #2]
        ORR     R0, R0, R1, LSL #16
        LDRB    R1, [R6, #3]
        ORR     R0, R0, R1, LSL #24
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T09 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "slot ",0
        ALIGN
        LDR     R0, =slot
        BL      phex
        SWI     WriteS
        =       "crctab ",0
        ALIGN
        LDR     R0, =crc_table
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T09 EXPECT about 20-40 s",0
        ALIGN
        SWI     NewLine

; --------------------------
; CRC table, then the check value.
        BL      make_table
        SWI     WriteS
        =       "T09 CRCCHK ",0
        ALIGN
        MVN     R12, #0
        LDR     R4, =check_str
chk_loop
        LDRB    R5, [R4], #1
        CMP     R5, #0
        BEQ     chk_done
        BL      crc_byte
        B       chk_loop
chk_done
        MVN     R0, R12
        BL      phex
        SWI     NewLine

; --------------------------
; The table. R6 = form, R7 = opcode, R8 = S, R9 = Rn index,
; R10 = Rm index, R11 = flags index, R12 = block CRC.
        MVN     R0, #0
        LDR     R1, =all_crc
        STR     R0, [R1]
        BL      read_time
        LDR     R1, =t0
        STR     R0, [R1]

        MOV     R6, #0
form_loop
        MOV     R7, #0
op_loop
        CMP     R7, #0
        BLEQ    line_a
        CMP     R7, #8
        BLEQ    line_b
        MOV     R8, #0
s_loop
        CMP     R8, #0                  ; S = 0 with opcodes 8-11:
        BNE     s_run                   ; skipped (review F03)
        CMP     R7, #8
        BLO     s_run
        CMP     R7, #11
        BLS     s_next
s_run
        BL      build
        MVN     R12, #0
        MOV     R9, #0
rn_loop
        MOV     R10, #0
rm_loop
        MOV     R11, #0
fl_loop
        BL      runcase
        BL      crc_word
        BL      crc_flags
        ADD     R11, R11, #1
        CMP     R11, #NFLAG
        BNE     fl_loop
        ADD     R10, R10, #1
        CMP     R6, #NIMM
        MOVLO   R0, #1
        MOVHS   R0, #NVAL
        CMP     R10, R0
        BNE     rm_loop
        ADD     R9, R9, #1
        CMP     R9, #NVAL
        BNE     rn_loop
        MVN     R0, R12                 ; the block's CRC
        BL      phexs
        LDR     R1, =all_crc            ; add it to the overall CRC
        LDR     R12, [R1]
        BL      crc_word
        LDR     R1, =all_crc
        STR     R12, [R1]
s_next
        ADD     R8, R8, #1
        CMP     R8, #2
        BNE     s_loop
        ADD     R7, R7, #1
        CMP     R7, #16
        BNE     op_loop
        SWI     NewLine
        ADD     R6, R6, #1
        CMP     R6, #NFORM
        BNE     form_loop

        BL      read_time
        LDR     R1, =t0
        LDR     R1, [R1]
        SUB     R4, R0, R1

        SWI     WriteS
        =       "T09 ALL   ",0
        ALIGN
        LDR     R1, =all_crc
        LDR     R0, [R1]
        MVN     R0, R0
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T09 TIME  ",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     NewLine

; --------------------------
; Sample cases in full. R12 = pointer into the samples table.
        LDR     R12, =samples
samp_loop
        LDR     R0, [R12], #4
        CMN     R0, #1                  ; &FFFFFFFF ends the table
        BEQ     samp_done
        AND     R6, R0, #&FF
        MOV     R7, R0, LSR #8
        AND     R7, R7, #&F
        MOV     R8, R0, LSR #12
        AND     R8, R8, #1
        MOV     R9, R0, LSR #16
        AND     R9, R9, #&F
        MOV     R10, R0, LSR #20
        AND     R10, R10, #&F
        MOV     R11, R0, LSR #24
        AND     R11, R11, #&F
        BL      build
        BL      runcase
        LDR     R1, =res_r                ; keep result and flags
        STR     R0, [R1]
        LDR     R1, =res_c
        STR     R5, [R1]

        SWI     WriteS
        =       "T09 S i=",0
        ALIGN
        LDR     R0, =slot
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "n=",0
        ALIGN
        LDR     R1, =values
        LDR     R0, [R1, R9, LSL #2]
        BL      phex
        SWI     WriteS
        =       "m=",0
        ALIGN
        LDR     R1, =values
        LDR     R0, [R1, R10, LSL #2]
        BL      phex
        SWI     WriteS
        =       "s=",0
        ALIGN
        LDR     R0, =rs_val
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "f=",0
        ALIGN
        LDR     R1, =flagsin
        LDR     R0, [R1, R11, LSL #2]
        MOV     R0, R0, LSR #28
        BL      pnib
        SWI     WriteS
        =       " r=",0
        ALIGN
        LDR     R0, =res_r
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "c=",0
        ALIGN
        LDR     R0, =res_c
        LDR     R0, [R0]
        BL      pnib
        SWI     NewLine
        B       samp_loop
samp_done

        SWI     WriteS
        =       "T09 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; --------------------------
; line_a, line_b: start a block line, "T09 F=<ff> A " or "... B ".
; line_b ends the A line first. Keep R6-R12.
line_a
        STMFD   SP!, {LR}
        SWI     WriteS
        =       "T09 F=",0
        ALIGN
        BL      pform
        SWI     WriteS
        =       " A ",0
        ALIGN
        LDMFD   SP!, {PC}

line_b
        STMFD   SP!, {LR}
        SWI     NewLine
        SWI     WriteS
        =       "T09 F=",0
        ALIGN
        BL      pform
        SWI     WriteS
        =       " B ",0
        ALIGN
        LDMFD   SP!, {PC}

; pform: print R6 as two hex digits.
pform
        STMFD   SP!, {R0, LR}
        MOV     R0, R6, LSR #4
        BL      pnib
        AND     R0, R6, #&F
        BL      pnib
        LDMFD   SP!, {R0, PC}

; build: make the instruction for form R6, opcode R7, S bit R8 and put
; it in the slot; put the form's R3 value in rs_val. Uses R0-R2.
build
        LDR     R1, =forms
        ADD     R1, R1, R6, LSL #3
        LDMIA   R1, {R0, R2}
        LDR     R1, =rs_val
        STR     R2, [R1]
        ORR     R0, R0, #&E0000000      ; condition AL
        ORR     R0, R0, R7, LSL #21     ; opcode
        ORR     R0, R0, R8, LSL #20     ; S
        CMP     R7, #13                 ; MOV and MVN: Rn field 0
        CMPNE   R7, #15
        ORRNE   R0, R0, #&10000         ; others: Rn = R1
        LDR     R1, =slot
        STR     R0, [R1]
        MOV     PC, LR

; runcase: run the slot with Rn value R9, Rm value R10 and flags R11
; (indices). Returns R0 = result, R5 = flags out (NZCV in bits 3-0).
; Uses R1-R4.
runcase
        STMFD   SP!, {LR}
        LDR     R4, =values
        LDR     R1, [R4, R9, LSL #2]
        LDR     R2, [R4, R10, LSL #2]
        LDR     R3, =rs_val
        LDR     R3, [R3]
        LDR     R4, =flagsin
        LDR     R4, [R4, R11, LSL #2]
        LDR     R0, =&5A5A5A5A
        TEQP    R4, #0                  ; flags = R4 bits 31-28
        BL      slot
        LDMFD   SP!, {PC}

; crc_word: add R0 to the CRC in R12, four bytes, low byte first.
; crc_flags: add the low byte of R5 to the CRC in R12.
; crc_byte: the same as crc_flags (used for the check string).
; Use R0-R3.
crc_word
        LDR     R3, =crc_table
        MOV     R2, #4
cw_byte
        EOR     R1, R12, R0
        AND     R1, R1, #&FF
        LDR     R1, [R3, R1, LSL #2]
        EOR     R12, R1, R12, LSR #8
        MOV     R0, R0, LSR #8
        SUBS    R2, R2, #1
        BNE     cw_byte
        MOV     PC, LR

crc_flags
crc_byte
        LDR     R3, =crc_table
        EOR     R1, R12, R5
        AND     R1, R1, #&FF
        LDR     R1, [R3, R1, LSL #2]
        EOR     R12, R1, R12, LSR #8
        MOV     PC, LR

; make_table: the 256-word CRC-32 table. Uses R0-R3, R5.
make_table
        LDR     R3, =crc_table
        LDR     R2, =&EDB88320
        MOV     R0, #0
mt_i
        MOV     R1, R0
        MOV     R5, #8
mt_bit
        TST     R1, #1
        MOV     R1, R1, LSR #1
        EORNE   R1, R1, R2
        SUBS    R5, R5, #1
        BNE     mt_bit
        STR     R1, [R3, R0, LSL #2]
        ADD     R0, R0, #1
        CMP     R0, #256
        BNE     mt_i
        MOV     PC, LR

; read_time: R0 = low word of TIME (OSWORD 1). Uses R1.
read_time
        STMFD   SP!, {LR}
        LDR     R1, =time_buf
        MOV     R0, #1
        SWI     Word
        LDR     R0, [R1]
        LDMFD   SP!, {PC}

; phex: print R0 as "&xxxxxxxx ". Keeps R0-R12.
phex
        STMFD   SP!, {R1, R2, LR}
        MOV     R1, R0
        SWI     &100+"&"
        MOV     R2, #28
phex_digit
        MOV     R0, R1, LSR R2
        AND     R0, R0, #&F
        ADD     R0, R0, #"0"
        CMP     R0, #"9"
        ADDHI   R0, R0, #7
        SWI     WriteC
        SUBS    R2, R2, #4
        BPL     phex_digit
        SWI     &100+" "
        MOV     R0, R1
        LDMFD   SP!, {R1, R2, PC}

; phexs: print R0 as "xxxxxxxx " (no &). Keeps R0-R12.
phexs
        STMFD   SP!, {R1, R2, LR}
        MOV     R1, R0
        MOV     R2, #28
phexs_digit
        MOV     R0, R1, LSR R2
        AND     R0, R0, #&F
        ADD     R0, R0, #"0"
        CMP     R0, #"9"
        ADDHI   R0, R0, #7
        SWI     WriteC
        SUBS    R2, R2, #4
        BPL     phexs_digit
        SWI     &100+" "
        MOV     R0, R1
        LDMFD   SP!, {R1, R2, PC}

; pnib: print the low four bits of R0 as one hex digit. Keeps R1-R12.
pnib
        AND     R0, R0, #&F
        ADD     R0, R0, #"0"
        CMP     R0, #"9"
        ADDHI   R0, R0, #7
        SWI     WriteC
        MOV     PC, LR

        LTORG

; --------------------------
; The slot: the instruction under test (written by build), then the
; flags are read with conditional instructions and control returns.
slot    &       0
        MOV     R5, #0
        ORRMI   R5, R5, #8
        ORREQ   R5, R5, #4
        ORRCS   R5, R5, #2
        ORRVS   R5, R5, #1
        MOV     PC, LR

values  &       &00000000, &00000001, &7FFFFFFF, &80000000
        &       &FFFFFFFF, &B4C3D2E1
flagsin &       &00000000, &F0000000, &20000000, &D0000000

forms
        FORM    &02000000, 0            ;  0 #0
        FORM    &020000FF, 0            ;  1 #&FF
        FORM    &02000101, 0            ;  2 #&40000000 (1 ROR 2)
        FORM    &02000102, 0            ;  3 #&80000000 (2 ROR 2)
        FORM    &020004FF, 0            ;  4 #&FF000000 (&FF ROR 8)
        FORM    &020001FF, 0            ;  5 #&C000003F (&FF ROR 2)
        FORM    &00000002, 0            ;  6 R2 (LSL #0)
        FORM    &00000082, 0            ;  7 R2,LSL #1
        FORM    &00000F82, 0            ;  8 R2,LSL #31
        FORM    &000000A2, 0            ;  9 R2,LSR #1
        FORM    &00000022, 0            ; 10 R2,LSR #32
        FORM    &000000C2, 0            ; 11 R2,ASR #1
        FORM    &00000042, 0            ; 12 R2,ASR #32
        FORM    &000000E2, 0            ; 13 R2,ROR #1
        FORM    &00000FE2, 0            ; 14 R2,ROR #31
        FORM    &00000062, 0            ; 15 R2,RRX
        FORM    &00000312, 0            ; 16 R2,LSL R3
        FORM    &00000312, 1            ; 17
        FORM    &00000312, 31           ; 18
        FORM    &00000312, 32           ; 19
        FORM    &00000312, 33           ; 20
        FORM    &00000312, 255          ; 21
        FORM    &00000312, &101         ; 22
        FORM    &00000332, 0            ; 23 R2,LSR R3
        FORM    &00000332, 1            ; 24
        FORM    &00000332, 31           ; 25
        FORM    &00000332, 32           ; 26
        FORM    &00000332, 33           ; 27
        FORM    &00000332, 255          ; 28
        FORM    &00000332, &101         ; 29
        FORM    &00000352, 0            ; 30 R2,ASR R3
        FORM    &00000352, 1            ; 31
        FORM    &00000352, 31           ; 32
        FORM    &00000352, 32           ; 33
        FORM    &00000352, 33           ; 34
        FORM    &00000352, 255          ; 35
        FORM    &00000352, &101         ; 36
        FORM    &00000372, 0            ; 37 R2,ROR R3
        FORM    &00000372, 1            ; 38
        FORM    &00000372, 31           ; 39
        FORM    &00000372, 32           ; 40
        FORM    &00000372, 33           ; 41
        FORM    &00000372, 255          ; 42
        FORM    &00000372, &101         ; 43

; Sample cases: form, opcode, S, Rn index, Rm index, flags index.
; Values 0:0 1:1 2:&7FFFFFFF 3:&80000000 4:&FFFFFFFF 5:&B4C3D2E1.
; Flags 0:0000 1:1111 2:0010 3:1101 (NZCV).
samples
        SAMP    6, 4, 1, 2, 1, 0        ; ADDS &7FFFFFFF+1: N, V
        SAMP    6, 5, 1, 4, 0, 2        ; ADCS &FFFFFFFF+0+C: Z, C
        SAMP    6, 2, 1, 3, 1, 0        ; SUBS &80000000-1: C, V
        SAMP    6, 6, 1, 0, 0, 0        ; SBCS 0-0-(1-C), C=0: -1
        SAMP    6, 7, 1, 1, 0, 2        ; RSCS 0-1-(1-C), C=1
        SAMP    6, 10, 1, 1, 1, 1       ; CMP 1,1: Z, C; R0 kept
        SAMP    6, 11, 1, 4, 1, 0       ; CMN -1,1: Z, C
        SAMP    15, 13, 1, 0, 3, 0      ; MOVS RRX &80000000, C in 0 (Q1)
        SAMP    15, 13, 1, 0, 3, 2      ; MOVS RRX &80000000, C in 1 (Q1)
        SAMP    40, 13, 1, 0, 3, 2      ; MOVS ROR 32, C in 1 (Q2)
        SAMP    41, 13, 1, 0, 1, 0      ; MOVS 1 ROR 33 (Q2, SW p.18)
        SAMP    10, 13, 1, 0, 3, 0      ; MOVS LSR #32
        SAMP    12, 13, 1, 0, 3, 0      ; MOVS ASR #32
        SAMP    19, 13, 1, 0, 1, 0      ; MOVS LSL 32
        SAMP    20, 13, 1, 0, 1, 2      ; MOVS LSL 33, C in 1
        SAMP    5, 13, 1, 0, 0, 0       ; MOVS #&C000003F: rotated imm
        SAMP    6, 0, 1, 4, 5, 3        ; ANDS, V in 1 kept
        SAMP    6, 13, 0, 0, 5, 1       ; MOV (no S): flags kept
        &       &FFFFFFFF

check_str =     "123456789",0
        ALIGN

rs_val  &       0
all_crc &       0
t0      &       0
res_r   &       0
res_c   &       0
time_buf &      0, 0

        ALIGN
crc_table %     1024
stack   %       &200
stack_top
code_end

        END
