; T07ADX v2 (25 Oct 2026) - real-AES test 7: address exception, own handler
;
; What it tests (aes-notes section 14, test 7; items 19 and 36; review
; F13, F23):
;   When the ARM1 raises an address exception (a data address with any
;   of bits 31-26 set), which address is checked, what R14 holds on
;   entry, and what happens to the registers involved.
;
; How: the program installs its own handler with SetEnv R7. The
; Executive's vector at &14 is LDR PC,ADXHAN (SRC, Kernel), so the
; handler is entered straight from the hardware vector, with the raw
; R14 (14 August build; the board's ROM may differ, so the words at
; &00, &04 and &14 are printed first). The handler stores R14 and its
; own R15 (mode and flags on entry), switches to user mode with
; TEQP PC,#0 and jumps to the case's fixed continuation address. It
; never works out a return address from R14 (review F13). Each case
; then prints what it found: x=0 no handler entered, x=1 address
; exception, x=2 data abort.
; v2: the same handler is also installed for data aborts (SetEnv R6).
; On the AES the ABORT pin is tied to 0 V, so x=2 should never appear
; there; BeebEm raised a data abort at C1 in v1, and the Executive's
; own handler then ended the program, so the other cases never ran.
;
; Cases, in run order (reads only; the ones expected not to trap go
; first, so a handler fault cannot cost them):
;   C0 BL adx_handler    a direct call in user mode, not an exception:
;                        checks the handler's record-and-continue
;                        path; expected x=1, d=4 (R14 from BL), h
;                        with mode bits 0 (user)
;   C1 LDR R0,[R1,#-8]   R1 = &04000004: address used &03FFFFFC (ROM)
;   C2 LDMIA R1,{R0,R2-R4} R1 = &03FFFFF8: words at &03FFFFF8, &03FFFFFC,
;                        then &04000000, &04000004
;   C3 LDR R0,[R1],#4    R1 = &03FFFFFC: post-indexed, base legal
;   C4 LDR R0,[R1,#0]    R1 = &04000000 (pre-indexed; AAsm makes
;                        plain [R1] post-indexed)
;   C5 LDR R0,[R1,#-4]   R1 = 0: address used &FFFFFFFC
;   C6 LDR R0,[R1],#-4   R1 = &04000000: post-indexed, base illegal
; R0, R2-R4 are set to &DEADBEEF before each case, so a load that did
; not happen shows.
;
; Expected on the ARM1 (SW 3.2, DS87 5.3.3, 6.5.5, 6.6.7; INF where the
; documents are generic):
;   C1 no exception (only the address actually used is checked);
;      r0 = ROM word at offset &3FFC if the ROM repeats every &4000.
;   C2 no exception (LDM/STM check the first address only; later ones
;      wrap to 26 bits): r0, r2 = ROM words at &3FF8, &3FFC; r3, r4 =
;      the words at &00 and &04 (compare with the VEC line). ARMARM96
;      says every data address is checked, which would trap here.
;   C3 no exception (the unmodified base is used); r1 = &04000000.
;   C4, C5, C6 exception: x=1, e = the instruction's address + 8 (in
;      bits 25-2), with the flags in bits 31-28 and mode 0 (user) in
;      bits 1-0; d = (e AND &03FFFFFC) - a = 8. Other candidates are 4
;      and 12. h = R15 in the handler: mode bits 3 (SVC) and I set
;      expected (INF). r0 = &DEADBEEF expected (no load, INF). C6's r1
;      shows whether the base was written back.
; 1.01 ROM words at &3FF8 and &3FFC are &FFFFFF00 and &FFFFFFFF.
;
; What it prints:
;   T07ADX ADDREX v2
;   T07 CMD, START, ADDR, EXPECT (as in T01)
;   T07 VEC  &00=<word> &04=<word> &14=<word>
;   T07 ENV  und=<R4> pab=<R5> dab=<R6> adx=<R7>   (SetEnv, no change)
;   T07 SET  adx=<handler> dab=<handler> old adx=<R7> dab=<R6>
;   T07 C<n> go b=<base> i=<instruction word>   (before each case)
;   T07 C<n> a=<address> x=<0/1/2> e=<R14> d=<offset> h=<R15 in handler>
;       (e, d and h only when x=1)
;       r0=.. r1=.. r2=.. r3=.. r4=..
;   T07 RESTORED adx=<R7> dab=<R6>   (after restoring)
;   T07 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and own variables only. Nothing below &1000 is
;     written. SetEnv changes only the data-abort and address-exception
;     handlers (R6, R7; R0-R2, R4, R5 are 0, R3 = 2: no change), and
;     both are put back before Exit.
;   - Reads: own data, the words at &00, &04 and &14, and the six case
;     reads above. No stores to computed addresses: a store whose
;     exception failed to happen would write low RAM (26-bit wrap), so
;     there is none. Every address that can reach the bus is ROM or
;     low RAM. No Tube access.
;   - User mode, except the handler (SVC, entered by the exception),
;     which uses only R8 and R9, makes no SWI call and does not touch
;     R13. TEQP PC,#0 is followed by MOV R0,R0 (rule 6).
;   - If the handler is never entered (an emulator without address
;     exceptions), every case reads harmless memory and the program
;     still completes.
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

; TCASE: one case. Prints the "go" line, runs $INSTR with R1 = $base,
; and prints what happened. The handler (if entered) continues at 20.
        MACRO
$lab    TCASE   $n,$base
$lab    ROUT
        MOV     R5, #$n
        ADR     R6, %F10
        ADR     R7, %F20
        LDR     R1, =$base
        BL      pre_case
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
        =       "T07ADX ADDREX v2",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T07 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T07 START ",0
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
        =       "T07 ADDR  code ",0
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
        LDR     R0, =adx_handler
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T07 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; --------------------------
; Vector words (read only).
        SWI     WriteS
        =       "T07 VEC  &00=",0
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
        =       "T07 ENV  und=",0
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

; Install the handlers: R6 (data abort) and R7 (address exception).
        BL      env_none
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_dab
        STMIA   R0, {R6, R7}            ; old_dab, old_adx
        SWI     WriteS
        =       "T07 SET  adx=",0
        ALIGN
        LDR     R0, =adx_handler
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        LDR     R0, =dab_handler
        BL      phex
        SWI     WriteS
        =       "old adx=",0
        ALIGN
        LDR     R0, =old_adx
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        LDR     R0, =old_dab
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

; --------------------------
; The cases. C0 calls the handler directly from user mode, to check
; its record-and-continue path on any machine (review F28).
INSTR   SETS    "BL      adx_handler"
c0      TCASE   0, 0
INSTR   SETS    "LDR     R0, [R1, #-8]"
c1      TCASE   1, &04000004
INSTR   SETS    "LDMIA   R1, {R0, R2-R4}"
c2      TCASE   2, &03FFFFF8
INSTR   SETS    "LDR     R0, [R1], #4"
c3      TCASE   3, &03FFFFFC
INSTR   SETS    "LDR     R0, [R1, #0]"
c4      TCASE   4, &04000000
INSTR   SETS    "LDR     R0, [R1, #-4]"
c5      TCASE   5, 0
INSTR   SETS    "LDR     R0, [R1], #-4"
c6      TCASE   6, &04000000

; --------------------------
; Put the old handlers back (R6, R7) and show them.
        BL      env_none
        LDR     R0, =old_dab
        LDMIA   R0, {R6, R7}
        MOV     R0, #0
        SWI     SetEnv
        BL      env_none
        SWI     SetEnv
        MOV     R8, R7
        MOV     R9, R6
        SWI     WriteS
        =       "T07 RESTORED adx=",0
        ALIGN
        MOV     R0, R8
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        MOV     R0, R9
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T07 DONE",0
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
; R2-R4 = SENT and R1 = base.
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

; case_tag: print "T07 C<n>".
case_tag
        STMFD   SP!, {LR}
        SWI     WriteS
        =       "T07 C",0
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
; h_hit = 1) or &10 (data abort, h_hit = 2) in SVC mode (INF), with
; the raw R14. Use R8 and R9 only; no SWI; R13 untouched.
adx_handler
        LDR     R9, =h_r14
        MOV     R8, #1
        B       h_common
dab_handler
        LDR     R9, =h_r14
        MOV     R8, #2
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
old_dab &       0
old_adx &       0

        ALIGN
stack   %       &200
stack_top
code_end

        END
