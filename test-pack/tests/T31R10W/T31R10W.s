; T31R10W v1 (3 Dec 2026) - closing real-AES set (AESTIER9), test 31: writes
; to region 10, aimed at the program's own buffer
;
; What it settles (results/closing-round-analysis.md, row S2; docs/HARDWARE.md,
; region10.write; docs/ship/arm1-and-aes.md, B8):
;   A read at &2000000 reaches nothing and sees the bus's last word (the
;   real AES, tests 25 and 4b). A write there is lost (AESulator's default,
;   region10.write discard; INF from DOC, HW 5.1.4: RAS and CAS need
;   /A24*/A25), or RAM is selected after all and the write lands in RAM at
;   the address less &2000000 (region10.write ram-repeat). Step 14.10 put
;   this down as unsettleable because the repeat could write over live
;   RAM. It can't here: with 4 MB fitted, RAM repeats every 4 MB (the real
;   AES, test 4 part 1), so &2000000 + D can only reach D, a buffer of this
;   program's own.
;
; How: handlers for data abort and address exception in place (SetEnv R6,
; R7), as T25, restored at the end. A two-word buffer D, a multiple of 16,
; both words &5A5A5A5A first. Then, each after a "trying" line:
;     W1  STR  R0,[&2000000+D]     R0 = &C0DE1234
;     W2  STRB R0,[&2000000+D+5]   R0 = &00000077
;   and after each, the words at D and D+4 and the fault record.
;   No read of region 10. No write anywhere else.
;
; The rivals, and what each predicts (predictions written before any run):
;                              W1: d     d4          W2: d     d4
;   A lost (AESulator's        &5A5A5A5A &5A5A5A5A   &5A5A5A5A &5A5A5A5A
;     default, discard)
;   B RAM repeated             &C0DE1234 &5A5A5A5A   &C0DE1234 &5A5A775A
;     (ram-repeat)
;   C anything else            a result: W1 at D+4, or the byte in another
;                              place, would say which address lines count
;   h = 0 each time under every rival: no abort (ABORT tied to 0 V, DOC,
;   clearer scan) and no address exception (inside 64 MB, DOC, SW 3.2).
;   A write elsewhere in RAM, not at D, would not be seen: no rival
;   predicts one (INF from the repeat every 4 MB).
;
; What it prints:
;   T31 R10W v1, CMD, START, ADDR (D shown), EXPECT (as in T25)
;   T31 <tag> trying <address>
;   T31 <tag> d=<word at D> d4=<word at D+4> h=<n> [e=<R14>]
;                                       (0 none, 1 address exception,
;                                        2 data abort)
;   T31 RESTORED adx=.. dab=..
;   T31 DONE
;
; Safety notes (rules in aes-notes section 14, as T25):
;   - Writes: own stack, own variables, and two writes in region 10, each
;     at &2000000 plus an address in this program's own buffer. Nothing
;     below &1000. SetEnv changes only R6 and R7, both restored before Exit.
;   - Reads: own data only. No Tube access, no read of region 10.
;   - User mode, except the handlers (SVC, entered by a fault).
;   - May it stop the board? Not expected. If it stops after a "trying"
;     line, that is the result: the run sheet says what to do.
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
        =       "T31 R10W v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T31 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T31 START ",0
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
        =       "T31 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "D ",0
        ALIGN
        LDR     R0, =bufD
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T31 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; Install the handlers: R6 (data abort) and R7 (address exception),
; so that a write that faults is recorded and the program goes on.
        BL      env_none
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_dab
        STMIA   R0, {R6, R7}            ; old_dab, old_adx

; The buffer D: both words &5A5A5A5A.
        LDR     R1, =bufD
        LDR     R0, =&5A5A5A5A
        STR     R0, [R1]
        STR     R0, [R1, #4]

        SWI     WriteS
        =       "T31 W1 trying &2000000+D",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_W1
        BL      h_arm
        LDR     R0, =&C0DE1234
        LDR     R1, =bufD+&2000000
        STR     R0, [R1]                ; the write (to region 10)
cont_W1
        SWI     WriteS
        =       "T31 W1 ",0
        ALIGN
        BL      p_buf
        BL      p_hit
        SWI     NewLine

        SWI     WriteS
        =       "T31 W2 trying &2000005+D",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_W2
        BL      h_arm
        MOV     R0, #&77
        LDR     R1, =bufD+&2000005
        STRB    R0, [R1]                ; the write (to region 10)
cont_W2
        SWI     WriteS
        =       "T31 W2 ",0
        ALIGN
        BL      p_buf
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
        =       "T31 RESTORED adx=",0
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
        =       "T31 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; p_buf: print "d=" and "d4=", the two words at D.
p_buf
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "d=",0
        ALIGN
        LDR     R0, =bufD
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "d4=",0
        ALIGN
        LDR     R0, =bufD
        LDR     R0, [R0, #4]
        BL      phex
        LDMFD   SP!, {R0, PC}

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
bufD    %       16
stack   %       &200
stack_top
code_end

        END
