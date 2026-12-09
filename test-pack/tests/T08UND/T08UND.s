; T08UND v1 (25 Oct 2026) - real-AES test 8: undefined instruction, own handler
;
; What it tests (aes-notes section 14, test 8; quirks Q3 and Q5; review
; F01, F10, F13, F24):
;   That coprocessor instructions trap as undefined on the ARM1 (it has
;   no coprocessor interface, Q5), what R14 holds on entry, and whether
;   an undefined instruction whose condition fails still traps (Q3:
;   the ARM1 traps, the ARM2 skips it).
;
; How: as T07ADX. The program installs its own handler for undefined
; instructions (SetEnv R4), and the same handler for data aborts (R6)
; and address exceptions (R7) so that nothing unexpected can end the
; run. The Executive's vector at &04 is LDR PC,UNDHAN (SRC, Kernel), so
; the handler is entered straight from the hardware vector with the raw
; R14 (14 August build; the board's ROM may differ, so the vector
; words are printed first). The handler stores R14 and its own R15,
; switches to user mode with TEQP PC,#0 and jumps to the case's fixed
; continuation address; it never works out a return from R14 (F13).
; x=0 no handler entered, 1 address exception, 2 data abort,
; 3 undefined instruction.
;
; "No FPE loaded" is recorded, not assumed (F10): the ENV line shows the
; undefined-instruction handler before the program changes it. An
; address in the ROM (&03xxxxxx; &030015C8 on the 1.01 ROM) is the
; Executive's own; an FPE would have put an address in RAM.
;
; Encodings: only the coprocessor space (SW p.36: Cond 110x and
; Cond 1110 trap), never the ARM2 "undefined" space Cond 011x...1xxxx,
; which on the ARM1 is a register-shifted LDR/STR (F01). Coprocessor 1
; (the FPE's). Every ARM register a case names is set first: R10 (the
; LDC/STC base) points at the program's own buffer, R0 (the MCR/MRC
; register) holds &DEADBEEF.
;   C0 BL und_handler    a direct call in user mode, not a trap: checks
;                        the handler path; expected x=3, d=4
;   C1 &EE000100  CDP p1,0,c0,c0,c0
;   C2 &EE000110  MCR p1,0,R0,c0,c0
;   C3 &EE100110  MRC p1,0,R0,c0,c0
;   C4 &ED9A0100  LDC p1,c0,[R10]
;   C5 &ED8A0100  STC p1,c0,[R10]
;   C6 &1E000100  CDPNE p1,0,c0,c0,c0 after CMP R0,R0 (Z set, so NE
;                 fails; not NV, F24)
;
; Expected on the ARM1 (SW 3.6, p.36; DS87 5.3.6; DS13 for Q3):
;   C1 to C5: x=3, d=4 (R14 = the instruction's address + 4: SW 3.6
;   returns by moving R14 to R15 "to the instruction following"), mode 0
;   and the flags in R14; h = R15 in the handler with mode 3 (SVC) and
;   I set. r0 = &DEADBEEF (nothing loaded). The buffer is not changed.
;   C6: x=3 on the ARM1 (Q3); x=0 on an ARM2 (skipped).
;
; What it prints:
;   T08UND UNDEF v1
;   T08 CMD, START, ADDR, EXPECT (as in T01)
;   T08 VEC  &00=.. &04=.. &10=.. &14=..
;   T08 ENV  und=<R4> pab=<R5> dab=<R6> adx=<R7>   (SetEnv, no change)
;   T08 SET  und=.. dab=.. adx=.. (ours), then OLD und=.. dab=.. adx=..
;   T08 C<n> go b=<R1, 0 here> i=<instruction word>
;   T08 C<n> a=<address> x=<0-3> e=<R14> d=<offset> h=<R15 in handler>
;       (e, d and h only when x is not 0)
;       r0=.. r1=.. r2=.. r3=.. r4=..
;   T08 BUF  <first two words of the buffer>   (should be &5A5A5A5A)
;   T08 RESTORED und=.. dab=.. adx=..
;   T08 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack, own variables and own 16-byte buffer (the STC
;     base, if it ever wrote). Nothing below &1000 is written. SetEnv
;     changes only the handlers R4, R6, R7 (R0-R2 and R5 are 0, R3 = 2:
;     no change); all three are put back before Exit.
;   - Reads: own data and the words at &00, &04, &10, &14. No Tube.
;   - User mode, except the handler (SVC, entered by the trap), which
;     uses only R8 and R9, makes no SWI call and does not touch R13.
;     TEQP PC,#0 is followed by MOV R0,R0 (rule 6).
;   - Run before any FPE program (F10); a fresh boot is best.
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
        BL      post_case
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T08UND UNDEF v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T08 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T08 START ",0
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
        =       "T08 ADDR  code ",0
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
        =       "T08 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; --------------------------
; Vector words (read only).
        SWI     WriteS
        =       "T08 VEC  &00=",0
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
        =       "T08 ENV  und=",0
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
        =       "T08 SET  und=",0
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
        =       "T08 OLD  und=",0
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
INSTR   SETS    "&       &EE000100"      ; CDP p1,0,c0,c0,c0
c1      TCASE   1, 0
INSTR   SETS    "&       &EE000110"      ; MCR p1,0,R0,c0,c0
c2      TCASE   2, 0
INSTR   SETS    "&       &EE100110"      ; MRC p1,0,R0,c0,c0
c3      TCASE   3, 0
INSTR   SETS    "&       &ED9A0100"      ; LDC p1,c0,[R10]
c4      TCASE   4, 0
INSTR   SETS    "&       &ED8A0100"      ; STC p1,c0,[R10]
c5      TCASE   5, 0
PRE     SETS    "CMP     R0, R0"         ; Z set: NE fails
INSTR   SETS    "&       &1E000100"      ; CDPNE p1,0,c0,c0,c0
c6      TCASE   6, 0

; The buffer should be untouched (&5A5A5A5A).
        SWI     WriteS
        =       "T08 BUF  ",0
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
        =       "T08 RESTORED und=",0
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
        =       "T08 DONE",0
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
; R2-R4 = SENT, R1 = base and R10 = buffer.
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
        LDR     R1, =case_rec
        LDR     R1, [R1]                ; base
        LDR     R0, =SENT
        MOV     R2, R0
        MOV     R3, R0
        MOV     R4, R0
        LDR     R10, =buffer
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
        SWI     NewLine
        LDMFD   SP!, {PC}

; case_tag: print "T08 C<n>".
case_tag
        STMFD   SP!, {LR}
        SWI     WriteS
        =       "T08 C",0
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
regs    &       0, 0, 0, 0, 0
old_und &       0
old_dab &       0
old_adx &       0
buffer  &       &5A5A5A5A, &5A5A5A5A, &5A5A5A5A, &5A5A5A5A

        ALIGN
stack   %       &200
stack_top
code_end

        END
