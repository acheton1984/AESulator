; T05Q1 v1 (24 Oct 2026) - real-AES test 5, part 1: ARM1 quirk Q1
;
; Test 5 is three programs, one per quirk (T05Q1, T05Q2, T05Q4), so that
; a crash in one cannot cost the others (rule 10; the overseer's request,
; 24 Oct 2026, after B-Em crashed in Q2). Run order on the day: Q1, Q4,
; then Q2. They replace T05QRK v3 (now in tests/old), with the same tests
; and the same output lines.
;
; What it tests (aes-notes section 4 quirks table and section 14, test 5;
; review F18):
;   Q1  RRX carry. MOVS Rd,Rm,RRX for the four combinations of bit 31
;       and bit 0 of Rm, each with carry in 0 and 1.
;       ARM1 (SW p.18, DS13): carry out = bit 0 OR bit 31.
;       ARM2 and later: carry out = bit 0.
;       They differ only for bit 31 = 1, bit 0 = 0 (Rm = &C0000002):
;       ARM1 gives C=1, ARM2 gives C=0. Result = (C in << 31) OR (Rm >> 1)
;       in both. N and Z follow the result.
;
; What it prints:
;   T05Q1 RRX v1
;   T05 CMD, START, ADDR, EXPECT (as in T01)
;   T05 Q1 op=<Rm> cin=<0/1> r=<result> c=<0/1> pc=<R15 read after>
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
;   - Ordinary encodings only. Expected run time: under 1 s.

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
        =       "T05Q1 RRX v1",0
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
        =       "T05 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; --------------------------
; Q1: RRX carry. R9 = operand index, R11 = carry in.
        MOV     R9, #0
q1_op
        LDR     R0, =q1_ops
        LDR     R5, [R0, R9, LSL #2]
        MOV     R11, #0
q1_cin
        CMP     R11, #0
        BNE     q1_c1
        CMN     R5, #0                  ; carry in 0: R5 + 0 never carries
        B       q1_do
q1_c1
        CMP     R5, R5                  ; carry in 1: R5 - R5 sets C
q1_do
        MOVS    R4, R5, RRX
        MOV     R7, PC
        MOVCC   R8, #0
        MOVCS   R8, #1
        SWI     WriteS
        =       "T05 Q1 op=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     WriteS
        =       "cin=",0
        ALIGN
        ADD     R0, R11, #"0"
        SWI     WriteC
        SWI     WriteS
        =       " r=",0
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
        ADD     R11, R11, #1
        CMP     R11, #2
        BNE     q1_cin
        ADD     R9, R9, #1
        CMP     R9, #4
        BNE     q1_op

        SWI     WriteS
        =       "T05 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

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

q1_ops  &       &40000002, &40000003, &C0000002, &C0000003

        ALIGN
stack   %       &200
stack_top
code_end

        END
