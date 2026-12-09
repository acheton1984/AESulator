; T04P2RX v4 (25 Oct 2026) - real-AES test 4, part 2: region 10, one read
;
; What it tests (aes-notes section 14, test 4; items 1, 51; review F05):
;   What a read of region 10 (&2000000-&2FFFFFF) does on the AES. The
;   PAL equations read so far decode nothing there (INF, item 1); UTIL
;   2.3 says "nothing: aborts are caused", but ABORT is tied to 0 V on
;   the AES (item 51). Whether the read returns a floating value, a
;   repeat of something, or hangs the board (if the wait-state logic
;   waits for an answer that never comes) is not known.
;
; How: one LDRB from &2000000, nothing else in region 10. R0 is set to
; &DEADBEEF first. The program prints a warning line, then waits for a
; key (v2, overseer, 25 Oct 2026): Y reads, any other key (or Escape)
; skips the read. So it can be left waiting, and nothing happens
; without a deliberate Y. If the board hangs, the screen shows where.
; On the disc it is run by RUN04N or RUN04Y: *EXEC replays keystrokes,
; so each exec file gives the answer (N or Y) after the program's name
; and then *SPOOL, which closes the log (USER, 25 Oct 2026). Typed by
; hand, the key comes from the keyboard.
; v4: the "now type *SPOOL" last line is gone (the exec file does it),
; and the warning line no longer says "if nothing follows, the board
; hung" (the key prompt always follows it; the hang marker is "reading
; now"). Handlers for data
; abort and address exception (SetEnv R6, R7) are in place, as in
; T07ADX v2, and restored at the end.
;
; Expected: UNK. The line shows r0 (the byte read, or &DEADBEEF if no
; load happened) and h (0 nothing, 1 address exception, 2 data abort;
; INF: 0 on the AES, since &2000000 is inside the 64 MB space and
; ABORT is tied low). Run late, on its own, after a results disc
; change (review F05, F09): if the board hangs, BREAK (drive idle),
; then Ctrl-BREAK, then a power cycle.
;
; What it prints:
;   T04P2RX REGION10 v4
;   T04 CMD, START, ADDR, EXPECT (as in T01)
;   T04 R10 about to read &02000000 with one LDRB
;   T04 R10 Y to go, other key skips: <key>
;   T04 R10 reading now        (v3: the last line before the read)
;   T04 R10 r0=<R0> h=<n>      (the first line after it)
;   (or, for any key but Y, "T04 R10 skipped")
; If "reading now" is the last line and nothing follows within 30 s,
; the board hung on the read: that is the result (overseer, 25 Oct).
;   T04 RESTORED adx=.. dab=..
;   T04 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and own variables only. Nothing below &1000 is
;     written. SetEnv changes only R6 and R7 (no change otherwise, UTIL
;     2.4.19), both restored before Exit.
;   - Reads: own data, and one byte at &2000000 (region 10). Never a
;     write to region 10. No Tube access.
;   - User mode, except the handlers (SVC, entered by a fault).
;   - May hang the board (F05): separate program, run late.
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
ReadC   *       &04
Exit    *       &11
SetEnv  *       &12

R10ADDR *       &2000000

SENT    *       &DEADBEEF

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T04P2RX REGION10 v4",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T04 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T04 START ",0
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
        =       "T04 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T04 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; Install the handlers: R6 (data abort) and R7 (address exception),
; so that a probe that faults is recorded and the program goes on.
        BL      env_none
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_dab
        STMIA   R0, {R6, R7}            ; old_dab, old_adx

; --------------------------
; The one read.
        SWI     WriteS
        =       "T04 R10 about to read &02000000 with one LDRB",0
        ALIGN
        SWI     NewLine
        SWI     WriteS
        =       "T04 R10 Y to go, other key skips: ",0
        ALIGN
        SWI     ReadC                   ; the key (from the keyboard)
        MOV     R4, R0
        CMP     R4, #" "                ; echo it if printable
        SWICS   WriteC
        SWI     NewLine
        CMP     R4, #"Y"
        CMPNE   R4, #"y"
        BEQ     r10_go
        SWI     WriteS
        =       "T04 R10 skipped",0
        ALIGN
        SWI     NewLine
        B       r10_end
r10_go
        ADR     R0, r10_cont
        BL      h_arm
        SWI     WriteS
        =       "T04 R10 reading now",0
        ALIGN
        SWI     NewLine
        LDR     R0, =SENT
        LDR     R1, =R10ADDR
        LDRB    R0, [R1]                ; the read (read only)
r10_cont
        LDR     R1, =r10_res
        STR     R0, [R1]
        SWI     WriteS
        =       "T04 R10 r0=",0
        ALIGN
        LDR     R1, =r10_res
        LDR     R0, [R1]
        BL      phex
        BL      p_hit
        SWI     NewLine
r10_end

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
        =       "T04 RESTORED adx=",0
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
        =       "T04 DONE",0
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

; p_hit: print " h=<n>" (0 none, 1 address exception, 2 data abort) and,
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
; h_hit = 1) or &10 (data abort, h_hit = 2) in SVC mode (INF), with the
; raw R14. Use R8 and R9 only; no SWI; R13 untouched.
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
