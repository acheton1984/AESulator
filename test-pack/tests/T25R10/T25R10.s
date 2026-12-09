; T25R10 v1 (18 Nov 2026) - final real-AES set, test 25: reads of region 10,
; as bytes and as words
;
; What it tests (results/real-aes-puzzles.md, closing list; docs/HARDWARE.md,
; region10.read):
;   On the day one LDRB at &2000000 gave &00, no exception (T04P2RX's Y
;   run, h = 0). The default (region10.read, INF from DOC, HW 5.1.4: RAS
;   and CAS need /A24*/A25, so nothing answers) gives the empty value of
;   ram.absent_bank, &FF a byte. Open: whether &00 repeats, and what a
;   word read gives.
;
; How: four reads, each with R0 = &DEADBEEF first and a "trying" line
; before it, with handlers for data abort and address exception in place
; (SetEnv R6, R7), as T04P2RX, restored at the end:
;     B0  LDRB R0,[&2000000]
;     B3  LDRB R0,[&2000003]
;     W0  LDR  R0,[&2000000]
;     W1  LDR  R0,[&2000100]
;   Reads only: never a write to region 10.
;
; Prediction, written before any run:
;   - h = 0 each time: no abort (ABORT tied to 0 V, DOC, clearer scan) and
;     no address exception (&2000000 is inside 64 MB, DOC, SW 3.2).
;   - B0 = &00 again (USER, the day). B3: &00 if the bus reads 0 on every
;     lane; else something else (UNK).
;   - W0, W1: &00000000 if the whole bus reads 0 (INF from B0); the
;     default's &FFFFFFFF is against the day's byte.
;   - r0 = &DEADBEEF: no load happened (a result).
;
; What it prints:
;   T25 R10 v1, CMD, START, ADDR, EXPECT (as in T17)
;   T25 <tag> trying <address>
;   T25 <tag> r0=<R0> h=<n> [e=<R14>]   (0 none, 1 address exception,
;                                        2 data abort)
;   T25 RESTORED adx=.. dab=..
;   T25 DONE
;
; Safety notes (rules in aes-notes section 14, as T04P2RX):
;   - Writes: own stack and own variables only. Nothing below &1000.
;     SetEnv changes only R6 and R7, both restored before Exit.
;   - Reads: own data, and four reads in region 10. No Tube access.
;   - User mode, except the handlers (SVC, entered by a fault).
;   - On the day the same LDRB returned at once. If the board stops after
;     a "trying" line, that is the result: the run sheet says what to do.
;   - Does not depend on the ROM version.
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
EnterSVC *      &16

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T25 R10 v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T25 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T25 START ",0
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
        =       "T25 ADDR  code ",0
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
        =       "T25 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; Install the handlers: R6 (data abort) and R7 (address exception),
; so that a read that faults is recorded and the program goes on.
        BL      env_none
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_dab
        STMIA   R0, {R6, R7}            ; old_dab, old_adx

        SWI     WriteS
        =       "T25 B0 trying &2000000",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_B0
        BL      h_arm
        LDR     R0, =&DEADBEEF
        LDR     R1, =&2000000
        LDRB    R0, [R1]                ; the read (read only)
cont_B0
        LDR     R1, =r10_res
        STR     R0, [R1]
        SWI     WriteS
        =       "T25 B0 r0=",0
        ALIGN
        LDR     R1, =r10_res
        LDR     R0, [R1]
        BL      phex
        BL      p_hit
        SWI     NewLine

        SWI     WriteS
        =       "T25 B3 trying &2000003",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_B3
        BL      h_arm
        LDR     R0, =&DEADBEEF
        LDR     R1, =&2000003
        LDRB    R0, [R1]                ; the read (read only)
cont_B3
        LDR     R1, =r10_res
        STR     R0, [R1]
        SWI     WriteS
        =       "T25 B3 r0=",0
        ALIGN
        LDR     R1, =r10_res
        LDR     R0, [R1]
        BL      phex
        BL      p_hit
        SWI     NewLine

        SWI     WriteS
        =       "T25 W0 trying &2000000",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_W0
        BL      h_arm
        LDR     R0, =&DEADBEEF
        LDR     R1, =&2000000
        LDR     R0, [R1]                ; the read (read only)
cont_W0
        LDR     R1, =r10_res
        STR     R0, [R1]
        SWI     WriteS
        =       "T25 W0 r0=",0
        ALIGN
        LDR     R1, =r10_res
        LDR     R0, [R1]
        BL      phex
        BL      p_hit
        SWI     NewLine

        SWI     WriteS
        =       "T25 W1 trying &2000100",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_W1
        BL      h_arm
        LDR     R0, =&DEADBEEF
        LDR     R1, =&2000100
        LDR     R0, [R1]                ; the read (read only)
cont_W1
        LDR     R1, =r10_res
        STR     R0, [R1]
        SWI     WriteS
        =       "T25 W1 r0=",0
        ALIGN
        LDR     R1, =r10_res
        LDR     R0, [R1]
        BL      phex
        BL      p_hit
        SWI     NewLine

; Put the old handlers back and show them.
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
        =       "T25 RESTORED adx=",0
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
        =       "T25 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; h_arm: clear the handler record and set the continuation to R0.
h_arm
        LDR     R1, =h_r14
        MOV     R2, #0
        STR     R2, [R1, #0]
        STR     R2, [R1, #4]
        STR     R2, [R1, #8]
        STR     R0, [R1, #12]
        MOV     PC, LR

; p_hit: print "h=<n>" (0 none, 1 address exception, 2 data abort) and,
; if not 0, " e=<R14>".
p_hit
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "h=",0
        ALIGN
        LDR     R0, =h_hit
        LDR     R0, [R0]
        ADD     R0, R0, #"0"
        SWI     WriteC
        LDR     R0, =h_hit
        LDR     R0, [R0]
        CMP     R0, #0
        BEQ     ph_done
        SWI     WriteS
        =       " e=",0
        ALIGN
        LDR     R0, =h_r14
        LDR     R0, [R0]
        BL      phex
ph_done
        LDMFD   SP!, {R0, PC}

; env_none: R0-R7 for a SetEnv call that changes nothing (all 0, R3 = 2).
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
; The handlers (T04P2RX's). Entered from the vector at &14 (address
; exception, h_hit = 1) or &10 (data abort, h_hit = 2) in SVC mode, with
; the raw R14. R8 and R9 only; no SWI; R13 untouched.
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
        MOV     R0, R0                  ; no banked register next
        LDR     PC, [R9, #12]           ; the case's continuation

        LTORG

; --------------------------
; Data.
r10_res &       0
h_r14   &       0
h_pc    &       0
h_hit   &       0
h_cont  &       0
old_dab &       0
old_adx &       0

        ALIGN
stack   %       &200
stack_top
code_end

        END
