; T33ADX v1 (3 Dec 2026) - closing real-AES set (AESTIER9), test 33: a store
; and an LDM that take an address exception
;
; What it settles (results/closing-round-analysis.md, rows S3 and S4;
; docs/HARDWARE.md, adx.store_to_load, ldm.fault_loads):
;   An access to an address with any of bits 26 to 31 set takes the address
;   exception (DOC, SW 3.2; the real AES, test 7 and test 11). What the
;   access itself does then is not in the manuals. AESulator's defaults: a
;   store runs its cycle as a read, so nothing is written (adx.store_to_load
;   true); an LDM still loads every register (ldm.fault_loads complete).
;   Test 7's C2 LDM started below 64 MB. No known program does either: a
;   filler, allowed for this closing round (owner, 3 Dec 2026).
;
; How: handlers for data abort and address exception in place (SetEnv R6,
; R7), as T25, restored at the end. Each case after a "trying" line; each
; address is &4000000 plus a buffer of this program's own, so the bus,
; which has 26 address lines, can reach only that buffer:
;     A1  STR   R0,[&4000000+E]          R0 = &C0DE1234; E = &5A5A5A5A first
;     A2  LDMIA R1,{R2-R5}               R1 = &4000000+F; F to F+12 hold
;                                        &A1A1A1A1 to &A4A4A4A4; R2 to R5
;                                        = &D2D2D2D2 to &D5D5D5D5 first
;     A3  LDMIA R1!,{R2-R5}              as A2, with writeback
;   The continuation stores R1 to R5 before anything else (R10 = their
;   place; the handler uses R8 and R9 only).
;
; The rivals, and what each predicts (predictions written before any run):
;   h = 1 (address exception) in every case, under every rival.
;   A1   e (the word at E)
;        A  nothing written (AESulator's default)          &5A5A5A5A
;        B  written at the wrapped address                 &C0DE1234
;   A2   r1, then r2 to r5
;        A  every register loaded (AESulator's default)    &4000000+F, &A1A1A1A1 &A2A2A2A2 &A3A3A3A3 &A4A4A4A4
;        B  loads stop at the fault, none loaded           &4000000+F, &D2D2D2D2 &D3D3D3D3 &D4D4D4D4 &D5D5D5D5
;        C  anything else, such as some loaded             a result
;   A3   as A2 for r2 to r5; r1:
;        the base + 16, all 32 bits (AESulator)            &4000010+F
;        the base + 16, 26 bits                            &0000010+F
;        the base not written back                         &4000000+F
;
; What it prints:
;   T33 ADX v1, CMD, START, ADDR (E, F shown), EXPECT (as in T25)
;   T33 <tag> trying <address>
;   T33 A1 e=<word at E> h=<n> [e=<R14>]
;   T33 <A2|A3> r1= r2= r3= r4= r5= h=<n> [e=<R14>]
;                                       (h: 0 none, 1 address exception,
;                                        2 data abort)
;   T33 RESTORED adx=.. dab=..
;   T33 DONE
;
; Safety notes (rules in aes-notes section 14, as T07 and T25):
;   - Writes: own stack and own variables; A1's store, which can reach
;     only E. Nothing below &1000. SetEnv changes only R6 and R7, both
;     restored before Exit.
;   - Reads: own data; A2's and A3's loads, which can reach only F.
;   - User mode, except the handlers (SVC, entered by the exception). The
;     handler is T25's (T04P2RX's), which ran on the board on 2 Dec.
;   - No Tube access, no region 10.
;   - May it stop the board? Not expected: test 7 took address exceptions
;     the same way on 15 Nov. If it stops after a "trying" line, that is
;     the result: the run sheet says what to do.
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
        =       "T33 ADX v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T33 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T33 START ",0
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
        =       "T33 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "E ",0
        ALIGN
        LDR     R0, =bufE
        BL      phex
        SWI     WriteS
        =       "F ",0
        ALIGN
        LDR     R0, =bufF
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T33 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; Install the handlers: R6 (data abort) and R7 (address exception),
; so that an access that faults is recorded and the program goes on.
        BL      env_none
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_dab
        STMIA   R0, {R6, R7}            ; old_dab, old_adx

; A1: the store. E = &5A5A5A5A first.
        LDR     R1, =bufE
        LDR     R0, =&5A5A5A5A
        STR     R0, [R1]
        SWI     WriteS
        =       "T33 A1 trying &4000000+E",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_A1
        BL      h_arm
        LDR     R0, =&C0DE1234
        LDR     R1, =bufE+&4000000
        STR     R0, [R1]                ; the store (address exception)
cont_A1
        SWI     WriteS
        =       "T33 A1 e=",0
        ALIGN
        LDR     R0, =bufE
        LDR     R0, [R0]
        BL      phex
        BL      p_hit
        SWI     NewLine

; A2: the LDM, no writeback.
        SWI     WriteS
        =       "T33 A2 trying &4000000+F",0
        ALIGN
        SWI     NewLine
        BL      fill_F
        ADR     R0, cont_A2
        BL      h_arm
        BL      set_regs
        LDMIA   R1, {R2-R5}             ; the LDM (address exception)
cont_A2
        STMIA   R10, {R1-R5}            ; first, before anything else
        SWI     WriteS
        =       "T33 A2 ",0
        ALIGN
        BL      p_regs
        BL      p_hit
        SWI     NewLine

; A3: the LDM with writeback.
        SWI     WriteS
        =       "T33 A3 trying &4000000+F",0
        ALIGN
        SWI     NewLine
        BL      fill_F
        ADR     R0, cont_A3
        BL      h_arm
        BL      set_regs
        LDMIA   R1!, {R2-R5}            ; the LDM (address exception)
cont_A3
        STMIA   R10, {R1-R5}            ; first, before anything else
        SWI     WriteS
        =       "T33 A3 ",0
        ALIGN
        BL      p_regs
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
        =       "T33 RESTORED adx=",0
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
        =       "T33 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; fill_F: F to F+12 = &A1A1A1A1 to &A4A4A4A4.
fill_F
        LDR     R1, =bufF
        LDR     R0, =&A1A1A1A1
        STR     R0, [R1], #4
        LDR     R0, =&A2A2A2A2
        STR     R0, [R1], #4
        LDR     R0, =&A3A3A3A3
        STR     R0, [R1], #4
        LDR     R0, =&A4A4A4A4
        STR     R0, [R1], #4
        MOV     PC, LR

; set_regs: R10 = res, R1 = &4000000+F, R2 to R5 = &D2D2D2D2 to &D5D5D5D5.
set_regs
        LDR     R10, =res
        LDR     R1, =bufF+&4000000
        LDR     R2, =&D2D2D2D2
        LDR     R3, =&D3D3D3D3
        LDR     R4, =&D4D4D4D4
        LDR     R5, =&D5D5D5D5
        MOV     PC, LR

; p_regs: print "r1=" to "r5=" from res.
p_regs
        STMFD   SP!, {R0, R1, R2, LR}
        LDR     R1, =res
        LDR     R2, =lab_r
p_regs_next
        MOV     R0, R2
        SWI     Write0
        ADD     R2, R2, #4
        LDR     R0, [R1], #4
        BL      phex
        LDR     R0, =lab_r+20
        CMP     R2, R0
        BNE     p_regs_next
        LDMFD   SP!, {R0, R1, R2, PC}
lab_r   =       "r1=",0,"r2=",0,"r3=",0,"r4=",0,"r5=",0
        ALIGN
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
h_r14   &       0
h_pc    &       0
h_hit   &       0
h_cont  &       0
old_dab &       0
old_adx &       0

        ALIGN   16
bufE    %       16
bufF    %       16
res     %       20
        ALIGN
stack   %       &200
stack_top
code_end

        END
