; T05Q2 v1 (24 Oct 2026) - real-AES test 5, part 2: ARM1 quirk Q2
;
; Test 5 is three programs, one per quirk (T05Q1, T05Q2, T05Q4), so that
; a crash in one cannot cost the others (rule 10; the overseer's request,
; 24 Oct 2026). Run order on the day: Q1, Q4, then Q2 (this one last: it
; may end the run, as it did in B-Em). Same tests and output lines as
; T05QRK v3.
;
; What it tests (aes-notes section 4 quirks table and section 14, test 5;
; review F18):
;   Q2  ROR by a register amount. MOVS Rd,Rm,ROR Rs, Rm = &80000081,
;       carry preset to 1. Order (overseer, 24 Oct 2026): Rs = 0, 31,
;       33, 40, 255, then the multiples of 32 (32, 64, 96) last. The
;       multiples of 32 are the case DS13 documents; the others are the
;       extra evidence for item 50 (SW p.18's "any amount above 31"), so
;       a crash late in the list still keeps the most results.
;       Each case first prints "T05 Q2 trying s=..." and only then does
;       the shift, so after a crash the last line on screen names the
;       amount. (B-Em crashed on 0 and 32 in T05QRK v1 and v2: after the
;       MOVS, R15 read with the mode bits at FIQ, then "branch through
;       0". Not the program: the next instruction already read the bad
;       mode, and nothing in user mode here can change it.)
;       ARM1: SW p.18 says carry out is always 0 for Rs > 31; DS13 says
;       0 for Rs = 32n. ARM2 and later (expected, for comparison):
;         Rs   result      C        Rs   result      C
;          0   &80000081   1 (kept)  40   &81800000   1
;         31   &00000103   0         64   &80000081   1
;         32   &80000081   1         96   &80000081   1
;         33   &C0000040   1        255   &00000103   0
;       So C = 0 at 33, 40, 64 or 96 is the ARM1 behaviour (SW p.18);
;       C = 0 at 32, 64, 96 only is the DS13 reading.
;
; What it prints:
;   T05Q2 ROR v1
;   T05 CMD, START, ADDR, EXPECT (as in T01)
;   T05 Q2 trying s=<Rs>      (before each shift)
;   T05 Q2 op=<Rm> s=<Rs> r=<result> c=<0/1> pc=<R15 read after>
;   T05 DONE
; c= is read with MOVCC/MOVCS. pc= is R15 read with MOV R7,PC straight
; after; its top four bits are N Z C V if R15 reads with the PSR (a
; second reading of the flags, review F18; this also shows what an R15
; read gives, test 10).
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and own variables only. Nothing below
;     &1000 is written.
;   - Reads: own data only. No ROM, no Tube access. User mode only.
;   - Ordinary encodings only (register-specified ROR). In B-Em the
;     amounts 0 and 32 crash the program; the Executive then prints a
;     message and a register dump and returns to the prompt (no hang).
;     The results printed before then are kept.
;   - Expected run time: under 1 s.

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

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T05Q2 ROR v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T05 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T05 START ",0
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
        =       "T05 ADDR  code ",0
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
        =       "T05 EXPECT under 1 s; multiples of 32 last",0
        ALIGN
        SWI     NewLine

; --------------------------
; Q2: ROR by register, carry preset to 1. R9 = amount index.
; Order: 0, 31, 33, 40, 255, then the multiples of 32.
        MOV     R9, #0
q2_amt
        LDR     R0, =q2_amts
        LDR     R6, [R0, R9, LSL #2]
        BL      q2_case
        ADD     R9, R9, #1
        CMP     R9, #8
        BNE     q2_amt

        SWI     WriteS
        =       "T05 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; q2_case: one Q2 line. In: R6 = rotate amount. Uses R0-R8.
q2_case
        STMFD   SP!, {LR}
        SWI     WriteS
        =       "T05 Q2 trying s=",0
        ALIGN
        MOV     R0, R6
        BL      phex
        SWI     NewLine
        LDR     R5, =&80000081
        CMP     R5, R5                  ; C = 1
        MOVS    R4, R5, ROR R6
        MOV     R7, PC
        MOVCC   R8, #0
        MOVCS   R8, #1
        SWI     WriteS
        =       "T05 Q2 op=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     WriteS
        =       "s=",0
        ALIGN
        MOV     R0, R6
        BL      phex
        SWI     WriteS
        =       "r=",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     WriteS
        =       "c=",0
        ALIGN
        ADD     R0, R8, #"0"
        SWI     WriteC
        SWI     WriteS
        =       " pc=",0
        ALIGN
        MOV     R0, R7
        BL      phex
        SWI     NewLine
        LDMFD   SP!, {PC}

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

q2_amts &       0, 31, 33, 40, 255, 32, 64, 96

        ALIGN
stack   %       &200
stack_top
code_end

        END
