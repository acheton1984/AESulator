; T10R15 v1 (25 Oct 2026) - real-AES test 10: R15 and transfer edge cases
;
; What it tests (aes-notes section 14, test 10; items 17, 18; review F25):
;   What the ARM1 gives when R15 is read as an operand or stored, and
;   what LDM and MOV do with the flag bits of a value loaded into R15.
;   User mode only (the privileged LDM ^ cases belong to test 11).
;
; How: each case prints a "go" line, sets the flags to N and C (TEQP
; with &A0000000: in user mode only the flags change), runs one
; instruction at address a, and reads back R0, the flags (by
; conditional instructions, not from R15) and the first two words of
; its own buffer. Cases 9 to 12 load R15 with the address of the
; instruction after the case (the continuation, c) with flag bits added.
;
;   C1  MOV R0,PC               R15 as Rm, no shift
;   C2  ADD R0,PC,#0            R15 as Rn
;   C3  MOV R0,PC,LSL R2        R15 as Rm with a register shift (R2 = 0)
;   C4  ADD R0,PC,R2,LSL R2     R15 as Rn with a register shift (R2 = 0)
;   C5  STR PC,[R10]            R15 stored by STR
;   C6  STMIA R10,{PC}          R15 stored by STM, alone
;   C7  STMIA R10,{R0,PC}       R15 stored by STM after R0
;   C8  LDR R0,[PC,#-8]         R15 as an LDR base: loads the word at
;                               a+8-8 = a, i.e. this instruction
;   C9  LDMIA R10,{PC}          word c + &F0000000, no ^
;   C10 LDMIA R10,{PC}^         same word, with ^
;   C11 MOV PC,R0               R0 = c + &50000000, no S
;   C12 MOVS PC,R0              same, with S
;
; Expected (SW pp.1, 17, 24, 40; ARMARM96 5.2.1; INF where marked):
;   C1  r0 = a+8 with the PSR: &A0000000 + a + 8, d=8 (SW p.17: Rm gives
;       PC and PSR)
;   C2  r0 = a+8 without the PSR, d=8 (SW p.17: Rn gives the PC only)
;   C3  d=12 with the PSR (INF: one extra cycle for the register shift;
;       later ARMs give PC+12 here)
;   C4  d=12 without the PSR (INF, as C3)
;   C5  m0 = PC with the PSR; d0 = 12 expected (DS87 6.5.4, ARM2, adapted;
;       ARMARM96: "IMPLEMENTATION DEFINED"; the board decides)
;   C6, C7 as C5, in m0 (C6) or m1 (C7); d = 12 expected (DS87 6.6.3);
;       m0 = &DEADBEEF in C7 (R0)
;   C8  r0 = the instruction word itself (i on the go line)
;   C9  f = A (N, C kept): without ^ only the PC is loaded (SW p.24)
;   C10 f = F: with ^ the flags come from the word (SW p.24; in user
;       mode only the flags can change)
;   C11 f = A: without S only the PC is written
;   C12 f = 5 (Z, V): with S the flags come from R0
;   Every case resumes at c. If one did not, the program would run on
;   into the next case's set-up, which still prints.
;
; What it prints:
;   T10R15 R15EDGE v1
;   T10 CMD, START, ADDR, EXPECT (as in T01)
;   T10 C<n> go i=<instruction word>
;   T10 C<n> a=<a> r0=<R0> d=<(R0 AND &03FFFFFC)-a> f=<NZCV>
;       m0=<buffer word 0> d0=<..> m1=<buffer word 1> d1=<..>
;   (d, d0, d1 print "-" where the value is still &DEADBEEF; in C8 d is
;   meaningless, since r0 is an instruction, not an address)
;   T10 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack, own variables and own 8-byte buffer (STR, STM
;     and the words for C9 and C10). Nothing below &1000 is written.
;   - Reads: own data only. No ROM, no Tube access. User mode only: no
;     TEQP or LDM ^ can change the mode here, and every value loaded
;     into R15 has mode bits 0 and I, F clear (rule 6 does not apply).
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

SENT    *       &DEADBEEF

        GBLS    INSTR                   ; the instruction a case runs
        GBLS    PRE                     ; one set-up instruction before it

; RCASE: one case. Prints the "go" line, sets R0 = SENT, R2 = 0,
; R10 = buffer (both words SENT) and the flags to N and C, runs $PRE
; (which must not change the flags) and $INSTR, and prints the result.
; R7 = the continuation address, for $PRE to use.
        MACRO
$lab    RCASE   $n
$lab    ROUT
        MOV     R5, #$n
        ADR     R6, %F10
        ADR     R7, %F20
        BL      pre_case
        $PRE
10
        $INSTR
20
        BL      post_case
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T10R15 R15EDGE v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T10 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T10 START ",0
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
        =       "T10 ADDR  code ",0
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
        =       "T10 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; --------------------------
PRE     SETS    "MOV     R0, R0"
INSTR   SETS    "MOV     R0, PC"
c1      RCASE   1
INSTR   SETS    "ADD     R0, PC, #0"
c2      RCASE   2
INSTR   SETS    "MOV     R0, PC, LSL R2"
c3      RCASE   3
INSTR   SETS    "ADD     R0, PC, R2, LSL R2"
c4      RCASE   4
INSTR   SETS    "STR     PC, [R10]"
c5      RCASE   5
INSTR   SETS    "STMIA   R10, {PC}"
c6      RCASE   6
INSTR   SETS    "STMIA   R10, {R0, PC}"
c7      RCASE   7
INSTR   SETS    "LDR     R0, [PC, #-8]"
c8      RCASE   8
PRE     SETS    "BL      put_cF"         ; buffer word 0 = c + &F0000000
INSTR   SETS    "LDMIA   R10, {PC}"
c9      RCASE   9
INSTR   SETS    "LDMIA   R10, {PC}^"
c10     RCASE   10
PRE     SETS    "ORR     R0, R7, #&50000000"
INSTR   SETS    "MOV     PC, R0"
c11     RCASE   11
INSTR   SETS    "MOVS    PC, R0"
c12     RCASE   12

        SWI     WriteS
        =       "T10 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; --------------------------
; pre_case: R5 = case number, R6 = a, R7 = c. Prints the go line, fills
; the buffer with SENT, sets R0 = SENT, R2 = 0, R10 = buffer, and leaves
; the flags at N and C. Keeps R7.
pre_case
        STMFD   SP!, {LR}
        LDR     R0, =case_no
        STMIA   R0, {R5, R6}            ; case_no, case_addr
        BL      case_tag
        SWI     WriteS
        =       " go i=",0
        ALIGN
        LDR     R0, [R6]
        BL      phex
        SWI     NewLine
        LDR     R10, =buffer
        LDR     R0, =SENT
        STR     R0, [R10, #0]
        STR     R0, [R10, #4]
        MOV     R2, #0
        MOV     R9, #&A0000000
        TEQP    R9, #0                  ; flags N, C (user mode: flags only)
        LDMFD   SP!, {PC}               ; no ^: flags kept

; put_cF: buffer word 0 = R7 + &F0000000. Keeps the flags.
put_cF
        ORR     R0, R7, #&F0000000
        STR     R0, [R10]
        MOV     PC, LR

; post_case: entered by BL straight after the case, flags as the case
; left them. Prints the result line.
post_case
        MOV     R8, #0                  ; flags first
        ORRMI   R8, R8, #8
        ORREQ   R8, R8, #4
        ORRCS   R8, R8, #2
        ORRVS   R8, R8, #1
        LDR     R9, =res
        STR     R0, [R9, #0]
        STR     R8, [R9, #4]
        STMFD   SP!, {LR}
        BL      case_tag
        SWI     WriteS
        =       " a=",0
        ALIGN
        LDR     R0, =case_addr
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "r0=",0
        ALIGN
        LDR     R0, =res
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "d=",0
        ALIGN
        LDR     R0, =res
        LDR     R0, [R0]
        BL      pdiff
        SWI     WriteS
        =       "f=",0
        ALIGN
        LDR     R0, =res
        LDR     R0, [R0, #4]
        BL      pnib
        SWI     NewLine
        SWI     WriteS
        =       "    m0=",0
        ALIGN
        LDR     R0, =buffer
        LDR     R0, [R0, #0]
        BL      phex
        SWI     WriteS
        =       "d0=",0
        ALIGN
        LDR     R0, =buffer
        LDR     R0, [R0, #0]
        BL      pdiff
        SWI     WriteS
        =       "m1=",0
        ALIGN
        LDR     R0, =buffer
        LDR     R0, [R0, #4]
        BL      phex
        SWI     WriteS
        =       "d1=",0
        ALIGN
        LDR     R0, =buffer
        LDR     R0, [R0, #4]
        BL      pdiff
        SWI     NewLine
        LDMFD   SP!, {PC}

; pdiff: print (R0 AND &03FFFFFC) - a as hex, or "- " if R0 = SENT
; (nothing was written there).
pdiff
        STMFD   SP!, {R1, LR}
        LDR     R1, =SENT
        CMP     R0, R1
        BNE     pd_val
        SWI     &100+"-"
        SWI     &100+" "
        LDMFD   SP!, {R1, PC}
pd_val
        BIC     R0, R0, #&FC000003
        LDR     R1, =case_addr
        LDR     R1, [R1]
        SUB     R0, R0, R1
        BL      phex
        LDMFD   SP!, {R1, PC}

; case_tag: print "T10 C<n>" (n in decimal, 1 to 19).
case_tag
        STMFD   SP!, {R1, LR}
        SWI     WriteS
        =       "T10 C",0
        ALIGN
        LDR     R0, =case_no
        LDR     R0, [R0]
        CMP     R0, #10
        BLO     ct_one
        SUB     R1, R0, #10
        SWI     &100+"1"
        MOV     R0, R1
ct_one
        BL      pnib
        LDMFD   SP!, {R1, PC}

; pnib: print the low four bits of R0 as one hex digit.
pnib
        AND     R0, R0, #&F
        ADD     R0, R0, #"0"
        CMP     R0, #"9"
        ADDHI   R0, R0, #7
        SWI     WriteC
        MOV     PC, LR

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

case_no   &     0
case_addr &     0
res     &       0, 0
buffer  &       0, 0

        ALIGN
stack   %       &200
stack_top
code_end

        END
