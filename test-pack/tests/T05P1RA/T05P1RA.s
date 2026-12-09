; T05P1RA v1 (25 Oct 2026) - real-AES test 5, redundant encodings, family A
;
; What it tests (aes-notes section 4, item 16, Q5; section 14 decisions):
;   What the ARM1 does with data-processing encodings that have a
;   register-controlled shift with bit 7 set (bits 7-4 = 1xx1).
;   Documents: DS87 6.3 (ARM2): "the zero in bit 7 of an instruction
;   with a register controlled shift is compulsory; a one in this bit
;   will cause the instruction to be a multiply or an undefined
;   instruction"; DS87 6.11/6.12 (ARM2): undefined Cond 0001 ... 1xx1,
;   multiply Cond 000000 A S ... 1001, and some codes "not defined but
;   do not cause the Undefined instruction trap"; DS13: the ARM2's
;   "previously redundant codes are now used for multiply and undefined
;   instructions". That the ARM1 did not decode these codes as multiply
;   or undefined is an inference (INF). ARM1 behaviour: UNK. The
;   ARM1's own manual defines bit 7 as 0 (SW 2.2.1, p.14: shift field
;   Rsss0xx1) and has no multiply (HW 1; DS13). The ARM2 meanings below
;   are adapted evidence, not predictions for the ARM1. Passages with
;   page numbers: notes/redundant-encodings-passages.md.
;
; Cases (R0 = &DEADBEEF, R1 = 7, R2 = 3, R3 = 5, flags N, C before each):
;   C0 BL und_handler (self-test of the handler path)
;   C1 &E0010293  AND space, 1001   ARM2 (DS87, adapted): MUL R1,R3,R2
;   C2 &E0210293  EOR space, 1001   ARM2 (adapted): MLA R1,R3,R2,R0
;   C3 &E0810293  ADD space, 1001   ARM2 (adapted): not defined, no trap
;   C4 &E00102B3  AND space, 1011   ARM2 (adapted): not defined, no trap
;   C5 &E1A002B3  MOV space, 1011   ARM2 (adapted): undefined (traps)
;   C6 &E1510293  CMP S=1, 1001     ARM2 (adapted): undefined (traps)
; Expected on the ARM1: UNK. No emulator result is a prediction.
; Possible outcomes, none predicted, each shown by the line:
; a trap as undefined (x=3); acting as some data-processing operation
; (r0 changed, flags changed, x=0); acting as multiply (r1 changed); or
; something else.
;
; Safety notes (rules in aes-notes section 14):
;   - May end the run (rule 10): its own program, in the "may end the
;     run" group, with handlers for undefined instruction (SetEnv R4),
;     data abort (R6) and address exception (R7), as T08UND; all three
;     restored before Exit.
;   - Rule 4: before each case every register an encoding field could
;     name is preset: R0 = &DEADBEEF, R1 = 7, R2 = 3, R3 = 5, R4 =
;     &DEADBEEF; none is R13, R14 or R15. No field names a base register
;     for a memory access (bits 27-26 are 00: data-processing space).
;   - Writes: own stack, own variables, own buffer. Nothing below &1000.
;   - User mode, except the handlers (SVC, entered by a trap).
;   - Expected run time: under 1 s.
;   - PENDING (25 Oct 2026): the overseer is to check the document
;     passages for this family before it goes on a disc.
;
; What it prints: as T08UND, plus f=<NZCV after the case> on each r0
; line (meaningful only when x=0).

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
GetEnv  *       &10
Exit    *       &11
SetEnv  *       &12

SENT    *       &DEADBEEF

        GBLS    INSTR                   ; the instruction a case runs
        GBLS    PRE                     ; an instruction just before it

; TCASE: one case. Prints the "go" line, runs $PRE then $INSTR with
; R1 = $base and R10 = buffer, and prints what happened. The handler
; (if entered) continues at 20.
        MACRO
$lab    TCASE   $n,$base
$lab    ROUT
        MOV     R5, #$n
        ADR     R6, %F10
        ADR     R7, %F20
        LDR     R1, =$base
        BL      pre_case
        $PRE
10
        $INSTR
20
        LDR     R9, =regs
        STMIA   R9, {R0-R4}
        MOV     R5, #0                  ; flags after the case (only
        ORRMI   R5, R5, #8              ; meaningful when x=0: a handler
        ORREQ   R5, R5, #4              ; returns with TEQP PC,#0)
        ORRCS   R5, R5, #2
        ORRVS   R5, R5, #1
        STR     R5, [R9, #20]
        BL      post_case
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T05P1RA REDUNDANT-A v1",0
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
        =       "handler ",0
        ALIGN
        LDR     R0, =und_handler
        BL      phex
        SWI     WriteS
        =       "buf ",0
        ALIGN
        LDR     R0, =buffer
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
; Vector words (read only).
        SWI     WriteS
        =       "T05 VEC  &00=",0
        ALIGN
        MOV     R1, #0
        LDR     R0, [R1, #&00]
        BL      phex
        SWI     WriteS
        =       "&04=",0
        ALIGN
        MOV     R1, #0
        LDR     R0, [R1, #&04]
        BL      phex
        SWI     WriteS
        =       "&10=",0
        ALIGN
        MOV     R1, #0
        LDR     R0, [R1, #&10]
        BL      phex
        SWI     WriteS
        =       "&14=",0
        ALIGN
        MOV     R1, #0
        LDR     R0, [R1, #&14]
        BL      phex
        SWI     NewLine

; Current handlers: SetEnv with nothing changed returns them all.
        BL      env_none
        SWI     SetEnv
        MOV     R8, R4
        MOV     R9, R5
        MOV     R10, R6
        MOV     R11, R7
        SWI     WriteS
        =       "T05 ENV  und=",0
        ALIGN
        MOV     R0, R8
        BL      phex
        SWI     WriteS
        =       "pab=",0
        ALIGN
        MOV     R0, R9
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        MOV     R0, R10
        BL      phex
        SWI     WriteS
        =       "adx=",0
        ALIGN
        MOV     R0, R11
        BL      phex
        SWI     NewLine

; Install the handlers: R4 (undefined), R6 (data abort), R7 (address
; exception).
        BL      env_none
        LDR     R4, =und_handler
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_und
        STMIA   R0, {R4, R6, R7}        ; old_und, old_dab, old_adx
        SWI     WriteS
        =       "T05 SET  und=",0
        ALIGN
        LDR     R0, =und_handler
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        LDR     R0, =dab_handler
        BL      phex
        SWI     WriteS
        =       "adx=",0
        ALIGN
        LDR     R0, =adx_handler
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T05 OLD  und=",0
        ALIGN
        LDR     R1, =old_und
        LDR     R0, [R1, #0]
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        LDR     R1, =old_und
        LDR     R0, [R1, #4]
        BL      phex
        SWI     WriteS
        =       "adx=",0
        ALIGN
        LDR     R1, =old_und
        LDR     R0, [R1, #8]
        BL      phex
        SWI     NewLine

; --------------------------
; The cases. C0 calls the handler directly from user mode, to check
; its record-and-continue path on any machine (review F28).
PRE     SETS    "MOV     R0, R0"
INSTR   SETS    "BL      und_handler"
c0      TCASE   0, 0
PRE     SETS    "TEQP    R9, #0"         ; flags N, C (R9 = &A0000000)
INSTR   SETS    "&       &E0010293"      ; AND space, 1001 (ARM2 MUL)
c1      TCASE   1, 0
INSTR   SETS    "&       &E0210293"      ; EOR space, 1001 (ARM2 MLA)
c2      TCASE   2, 0
INSTR   SETS    "&       &E0810293"      ; ADD space, 1001
c3      TCASE   3, 0
INSTR   SETS    "&       &E00102B3"      ; AND space, 1011
c4      TCASE   4, 0
INSTR   SETS    "&       &E1A002B3"      ; MOV space, 1011
c5      TCASE   5, 0
INSTR   SETS    "&       &E1510293"      ; CMP S=1, 1001
c6      TCASE   6, 0

; The buffer should be untouched (&5A5A5A5A).
        SWI     WriteS
        =       "T05 BUF  ",0
        ALIGN
        LDR     R1, =buffer
        LDR     R0, [R1, #0]
        BL      phex
        LDR     R1, =buffer
        LDR     R0, [R1, #4]
        BL      phex
        SWI     NewLine

; --------------------------
; Put the old handlers back (R4, R6, R7) and show them.
        BL      env_none
        LDR     R0, =old_und
        LDMIA   R0, {R4, R6, R7}
        MOV     R0, #0
        SWI     SetEnv
        BL      env_none
        SWI     SetEnv
        MOV     R8, R4
        MOV     R9, R6
        MOV     R10, R7
        SWI     WriteS
        =       "T05 RESTORED und=",0
        ALIGN
        MOV     R0, R8
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        MOV     R0, R9
        BL      phex
        SWI     WriteS
        =       "adx=",0
        ALIGN
        MOV     R0, R10
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T05 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; --------------------------
; env_none: R0-R7 for a SetEnv call that changes nothing (all 0,
; R3 = 2).
env_none
        MOV     R0, #0
        MOV     R1, #0
        MOV     R2, #0
        MOV     R3, #2
        MOV     R4, #0
        MOV     R5, #0
        MOV     R6, #0
        MOV     R7, #0
        MOV     PC, LR

; pre_case: R5 = case number, R6 = address of the case's instruction,
; R7 = continuation address, R1 = base. Prints the "go" line, clears
; the handler record, sets the continuation, and returns with R0 and
; R0 = R4 = SENT, R1 = 7, R2 = 3, R3 = 5, R10 = buffer, R9 = &A0000000.
pre_case
        STMFD   SP!, {LR}
        LDR     R0, =case_rec
        STMIA   R0, {R1, R5, R6}        ; base, case number, address
        LDR     R0, =h_r14
        MOV     R2, #0
        STR     R2, [R0, #0]            ; h_r14
        STR     R2, [R0, #4]            ; h_pc
        STR     R2, [R0, #8]            ; h_hit
        STR     R7, [R0, #12]           ; h_cont
        BL      case_tag
        SWI     WriteS
        =       " go b=",0
        ALIGN
        LDR     R0, =case_rec
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "i=",0
        ALIGN
        LDR     R0, =case_addr
        LDR     R0, [R0]
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine
        LDR     R0, =SENT               ; every register a field can name
        MOV     R1, #7
        MOV     R2, #3
        MOV     R3, #5
        MOV     R4, R0
        LDR     R10, =buffer
        MOV     R9, #&A0000000          ; for the TEQP before each case
        LDMFD   SP!, {PC}

; post_case: print the result line from regs and the handler record.
post_case
        STMFD   SP!, {LR}
        BL      case_tag
        SWI     WriteS
        =       " a=",0
        ALIGN
        LDR     R0, =case_addr
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "x=",0
        ALIGN
        LDR     R0, =h_hit
        LDR     R0, [R0]
        ADD     R0, R0, #"0"
        SWI     WriteC
        LDR     R0, =h_hit              ; e, d, h only if the handler ran
        LDR     R0, [R0]
        CMP     R0, #0
        BEQ     pc_regs
        SWI     WriteS
        =       " e=",0
        ALIGN
        LDR     R0, =h_r14
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "d=",0
        ALIGN
        LDR     R0, =h_r14
        LDR     R0, [R0]
        BIC     R0, R0, #&FC000003
        LDR     R1, =case_addr
        LDR     R1, [R1]
        SUB     R0, R0, R1
        BL      phex
        SWI     WriteS
        =       "h=",0
        ALIGN
        LDR     R0, =h_pc
        LDR     R0, [R0]
        BL      phex
pc_regs
        SWI     NewLine
        SWI     WriteS
        =       "    r0=",0
        ALIGN
        LDR     R1, =regs
        LDR     R0, [R1, #0]
        BL      phex
        SWI     WriteS
        =       "r1=",0
        ALIGN
        LDR     R1, =regs
        LDR     R0, [R1, #4]
        BL      phex
        SWI     WriteS
        =       "r2=",0
        ALIGN
        LDR     R1, =regs
        LDR     R0, [R1, #8]
        BL      phex
        SWI     WriteS
        =       "r3=",0
        ALIGN
        LDR     R1, =regs
        LDR     R0, [R1, #12]
        BL      phex
        SWI     WriteS
        =       "r4=",0
        ALIGN
        LDR     R1, =regs
        LDR     R0, [R1, #16]
        BL      phex
        SWI     WriteS
        =       "f=",0
        ALIGN
        LDR     R1, =regs
        LDR     R0, [R1, #20]
        AND     R0, R0, #&F
        ADD     R0, R0, #"0"
        CMP     R0, #"9"
        ADDHI   R0, R0, #7
        SWI     WriteC
        SWI     NewLine
        LDMFD   SP!, {PC}

; case_tag: print "T05 C<n>".
case_tag
        STMFD   SP!, {LR}
        SWI     WriteS
        =       "T05 C",0
        ALIGN
        LDR     R0, =case_rec
        LDR     R0, [R0, #4]
        ADD     R0, R0, #"0"
        SWI     WriteC
        LDMFD   SP!, {PC}

; phex: print R0 as "&xxxxxxxx ".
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

; --------------------------
; The handlers. Entered from the vector at &14 (address exception,
; h_hit = 1), &10 (data abort, h_hit = 2) or &04 (undefined
; instruction, h_hit = 3) in SVC mode (INF), with the raw R14. Use R8
; and R9 only; no SWI; R13 untouched.
adx_handler
        LDR     R9, =h_r14
        MOV     R8, #1
        B       h_common
dab_handler
        LDR     R9, =h_r14
        MOV     R8, #2
        B       h_common
und_handler
        LDR     R9, =h_r14
        MOV     R8, #3
h_common
        STR     R8, [R9, #8]            ; h_hit
        STR     LR, [R9, #0]            ; raw R14
        MOV     R8, PC                  ; R15 here: PC with mode, flags
        STR     R8, [R9, #4]
        TEQP    PC, #0                  ; user mode, interrupts on
        MOV     R0, R0                  ; no banked register next (rule 6)
        LDR     PC, [R9, #12]           ; the case's continuation

        LTORG

; --------------------------
; Data.
case_rec  &     0                       ; base (+0)
          &     0                       ; case number (+4)
case_addr &     0                       ; instruction address (+8)
h_r14   &       0
h_pc    &       0
h_hit   &       0
h_cont  &       0
regs    &       0, 0, 0, 0, 0, 0             ; R0-R4, flags
old_und &       0
old_dab &       0
old_adx &       0
buffer  &       &5A5A5A5A, &5A5A5A5A, &5A5A5A5A, &5A5A5A5A

        ALIGN
stack   %       &200
stack_top
code_end

        END
