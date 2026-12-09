; T24ROR v1 (18 Nov 2026) - final real-AES set, test 24: the carry out of a
; rotate by a register amount above 31
;
; What it tests (results/real-aes-puzzles.md, e; docs/HARDWARE.md,
; cpu.ror_reg_carry):
;   The day's T05Q2 and T09DP agree on one rule (puzzles, e): carry out =
;   bit 31 of Rm at 32, and 0 at 31, 33, 40 and 255. No document gives it.
;   Open: the multiples of 32 above 32 (64, 96 and up), where T05Q2's Rm
;   (&80000081, carry set first) could not tell the rules apart.
;   Candidate rules for an amount s above 31 (INF unless marked):
;     R1  carry = bit 31 of Rm when s's low five bits are 0, else 0
;         (fits every case of the day: T05Q2 and all T09DP CRCs)
;     LA  at s = 64, 96, ...: the carry is left alone, as for s = 0
;     B0  at s = 64, 96, ...: carry = bit 0 of Rm
;     A2  the ARM2's (DOC, DS87 6.3.3, adapted): bit 31 at 32n, else bit
;         (s - 1) mod 32; refuted at 33 and 255 by T09DP, kept for scale
;
; How: MOVS R4,R5,ROR R6 with R5 = Rm and R6 = s, once with the carry
; cleared first (CMN R5,#0) and once with it set (CMP R5,R5). The carry
; out is read with MOVCC/MOVCS. Each (s, Rm) prints one line; the line's
; start (s and Rm) is printed before the two shifts, so after a stop the
; last line on screen names the case.
;   s:  0, 1, 31, 32, 33, 34, 63, 64, 65, 95, 96, 97, 127, 128, 160, 192,
;       224, 255, &100, &120
;   Rm: &00000001, &7FFFFFFE (bit 31 clear), &80000000 (the control)
;   0, 1, 31, 32 and 33 are controls: T09DP already ran them.
;
; Prediction, written before any run. "c" prints two digits: the carry
; out with the carry cleared first, then with it set.
;   s                    Rm         R1   LA   B0   A2
;   64, 96, 128 to 224,  &00000001  00   01   11   00
;   and &120             &7FFFFFFE  00   01   00   00
;                        &80000000  11   01   00   11
;   33, 34, 63, 65, 95,  &00000001  00   00   00   (bit (s-1) mod 32)
;   97, 127              &7FFFFFFE  00   00   00   11, but 00 at 33, 65, 97
;                        &80000000  00   00   00   00
;   32                   any        bit 31 of Rm, twice (T09DP)
;   0, &100              any        01 (no shift: the carry is kept)
;   1, 31                as an ordinary rotate: bit 0, bit 30 of Rm
;   r (the result) is Rm rotated by s mod 32 in every rule (T05Q2's
;   values matched it on the day).
;
; What it prints:
;   T24 ROR v1, CMD, START, ADDR, EXPECT (as in T17)
;   T24 s=<s> m=<Rm> r=<result> c=<two digits>    (60 lines)
;   T24 DONE
;
; Safety notes (rules in aes-notes section 14, as T05Q2):
;   - Writes: own stack and own variables only. Nothing below &1000.
;   - Reads: own tables only. No ROM, no Tube access. User mode only.
;   - Ordinary encodings: MOVS with ROR by a register, CMP, CMN, MOVCC,
;     MOVCS. T05Q2 ran the same instruction with amounts up to 255 on the
;     day, and ended cleanly.
;   - Does not depend on the ROM version.
;   - Expected run time: about 5 s, mostly printing.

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
SetEnv  *       &12
EnterSVC *      &16

NS      *       20                      ; amounts
NM      *       3                       ; Rm values

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T24 ROR v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T24 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T24 START ",0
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
        =       "T24 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "stack ",0
        ALIGN
        LDR     R0, =stack_top
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T24 EXPECT about 5 s; c = carry out, cleared first then set",0
        ALIGN
        SWI     NewLine

        MOV     R9, #0                  ; amount index
s_loop
        MOV     R10, #0                 ; Rm index
m_loop
        LDR     R0, =amounts
        LDR     R6, [R0, R9, LSL #2]
        LDR     R0, =rms
        LDR     R5, [R0, R10, LSL #2]
        SWI     WriteS
        =       "T24 s=",0
        ALIGN
        MOV     R0, R6
        BL      phex
        SWI     WriteS
        =       "m=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        CMN     R5, #0                  ; C = 0
        MOVS    R4, R5, ROR R6
        MOVCC   R8, #"0"
        MOVCS   R8, #"1"
        CMP     R5, R5                  ; C = 1
        MOVS    R7, R5, ROR R6
        MOVCC   R3, #"0"
        MOVCS   R3, #"1"
        SWI     WriteS
        =       "r=",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     WriteS
        =       "c=",0
        ALIGN
        MOV     R0, R8
        SWI     WriteC
        MOV     R0, R3
        SWI     WriteC
        CMP     R4, R7                  ; the two results should agree
        BEQ     m_same
        SWI     WriteS
        =       " r1=",0
        ALIGN
        MOV     R0, R7
        BL      phex
m_same
        SWI     NewLine
        ADD     R10, R10, #1
        CMP     R10, #NM
        BNE     m_loop
        ADD     R9, R9, #1
        CMP     R9, #NS
        BNE     s_loop

        SWI     WriteS
        =       "T24 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; phex: print "&" and R0 as 8 hex digits, then a space.
; Keeps every register except R0.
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
        LDMFD   SP!, {R1, R2, PC}

        LTORG

; --------------------------
; Data (inside the program image).
        ALIGN
amounts &       0, 1, 31, 32, 33, 34, 63, 64, 65, 95, 96, 97
        &       127, 128, 160, 192, 224, 255, &100, &120
rms     &       &00000001, &7FFFFFFE, &80000000
stack   %       &200
stack_top
code_end

        END
