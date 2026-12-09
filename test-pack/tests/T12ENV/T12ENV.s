; T12ENV v1 (25 Oct 2026) - real-AES test 12: GetEnv and SetEnv report
;
; What it tests (aes-notes section 14, test 12; review F02):
;   The Executive's view of memory and its handlers, read only: the RAM
;   limit from GetEnv, and from a SetEnv call that changes nothing the
;   exit routine, memory limit, real end, buffering flag and the four
;   exception handlers. Compare lim and end with the RAM size in K in
;   the boot banner. Run on the fresh boot, straight after test 15
;   (*EXEC SNAP), before anything that changes handlers or vectors
;   (overseer, 25 Oct 2026).
;
; The call follows the manual (DOC, UTIL 2.4.19): R0-R2 and R4-R7 = 0
; ("0 if no change"), R3 = 2 ("anything else no change"); SetEnv returns
; the previous values in R0-R7. The 14 August source agrees (SRC,
; Middle SSTENV).
;
; Expected (1.01 ROM, 4 MB; MAME and B-Em, 24-25 Oct): GetEnv limit
; &003FB000 (20 KB of file buffers below 4 MB, UTIL 2.3) with buffering
; on; handlers in ROM (&030015C8, &0300171C, &03001750, &03001784 on the
; 1.01 ROM). No prediction for the real end or the board.
;
; What it prints:
;   T12ENV ENVREPORT v1
;   T12 CMD, START, ADDR, EXPECT (as in T01)
;   T12 GETENV lim=<R1> time=<5-byte start time, high byte first>
;   T12 SETENV exit=<R0> lim=<R1> end=<R2> buf=<R3>
;   T12 SETENV und=<R4> pab=<R5> dab=<R6> adx=<R7>
;   T12 GAP    end-lim=<R2-R1>
;   T12 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack only. SetEnv is called with every argument
;     meaning "no change". Nothing below &1000 is written.
;   - Reads: own data only. No ROM, no Tube access. User mode only.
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
SetEnv  *       &12

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T12ENV ENVREPORT v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T12 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T12 START ",0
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
        =       "T12 ADDR  code ",0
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
        =       "T12 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; --------------------------
        SWI     GetEnv
        MOV     R5, R1
        MOV     R6, R2
        SWI     WriteS
        =       "T12 GETENV lim=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     WriteS
        =       "time=",0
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

        MOV     R0, #0                  ; SetEnv, nothing changed
        MOV     R1, #0
        MOV     R2, #0
        MOV     R3, #2
        MOV     R4, #0
        MOV     R5, #0
        MOV     R6, #0
        MOV     R7, #0
        SWI     SetEnv
        LDR     R8, =env
        STMIA   R8, {R0-R7}

        SWI     WriteS
        =       "T12 SETENV exit=",0
        ALIGN
        LDR     R8, =env
        LDR     R0, [R8, #0]
        BL      phex
        SWI     WriteS
        =       "lim=",0
        ALIGN
        LDR     R0, [R8, #4]
        BL      phex
        SWI     WriteS
        =       "end=",0
        ALIGN
        LDR     R0, [R8, #8]
        BL      phex
        SWI     WriteS
        =       "buf=",0
        ALIGN
        LDR     R0, [R8, #12]
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T12 SETENV und=",0
        ALIGN
        LDR     R0, [R8, #16]
        BL      phex
        SWI     WriteS
        =       "pab=",0
        ALIGN
        LDR     R0, [R8, #20]
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        LDR     R0, [R8, #24]
        BL      phex
        SWI     WriteS
        =       "adx=",0
        ALIGN
        LDR     R0, [R8, #28]
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T12 GAP    end-lim=",0
        ALIGN
        LDR     R0, [R8, #8]
        LDR     R1, [R8, #4]
        SUB     R0, R0, R1
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T12 DONE",0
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

env     &       0, 0, 0, 0, 0, 0, 0, 0

        ALIGN
stack   %       &200
stack_top
code_end

        END
