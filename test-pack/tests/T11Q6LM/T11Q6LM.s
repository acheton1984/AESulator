; T11Q6LM v2 (25 Oct 2026) - real-AES test 11, Q6: LDM ^ with writeback, banked R13
;
; What it tests (aes-notes section 4 quirk Q6; section 14, test 5/11;
; review F08):
;   Q6 (DOC, DS13): "LDM of a single register with ^ and writeback, base
;   a banked register (e.g. LDMFD R13!,{PC}^), can write back to the
;   wrong bank, most probably user R13". The board confirms which bank
;   gets the written-back base.
;
; How: user R13 is noted. EnterSVC (SWI &16), then at once TEQP
; PC,#3+&0C000000 (SVC, IRQ and FIQ off). The real SVC R13 is saved in
; a fixed word of the program. A word W in the program is set to the
; continuation address + &8C000003 (N set, I and F set, mode 3 = SVC),
; R13 (SVC) is pointed at W, and the Q6 instruction runs:
;       LDMFD R13!,{PC}^
; v2 (overseer, 25 Oct 2026): before the LDM, W is read back and
; checked: its address part must lie inside the program and point at
; the continuation's first instruction (MOV R5,PC, &E1A0500F), and its
; PSR part must be &8C000003 (N; I and F set, so interrupts stay off;
; SVC mode). If not, the LDM is skipped, SVC R13 is left unchanged, and
; the program returns to user mode and prints "SKIPPED".
; It loads PC and PSR from W (so execution continues at the
; continuation, still in SVC with interrupts off, N set), and writes
; back W+4 to some R13. At the continuation: R15 is read (flags and
; mode as loaded), SVC R13 is read, user R13 is read by STM ^, and then
; SVC R13 is put back at once from the saved word, before anything
; else. TEQP PC,#0 returns to user mode; user R13 is put back from its
; saved value. Then everything is printed.
;
; Expected:
;   - Correct (ARM2) behaviour: svc r13 = W+4 (written back), user r13 =
;     the saved user value.
;   - ARM1 quirk (DS13, "most probably"): svc r13 = W (not written back),
;     user r13 = W+4.
;   - Other outcomes (both, neither) are recorded as found.
;   - pc after the LDM: N set, I and F set, mode 3: &8C0xxxxx + 3.
;
; What it prints:
;   T11Q6LM Q6 v2, T11 CMD, START, ADDR, EXPECT (as in T01)
;   T11 Q6   w=<address of W> user r13 before=..
;   T11 Q6   pc=<R15 after the LDM> svc r13=.. user r13=..
;   T11 Q6   restored svc r13=.. user r13=..
;   T11 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - May end the run: a separate program, run after the other tier 2
;     tests and before 4b (overseer, 25 Oct 2026). Fresh boot afterwards.
;   - Writes: own stack, own results words and W only. Nothing below
;     &1000.
;   - Privileged part: IRQ and FIQ off from the first instruction after
;     EnterSVC until the final TEQP PC,#0 (the loaded PSR keeps them off);
;     the real SVC R13 is saved in a fixed word before it is changed and
;     put back before any SWI (F14, EnterSVC rules); the user R13 is put
;     back in user mode from its saved value; no exception-causing
;     instruction in SVC mode. The loaded PC is the program's own
;     continuation and the loaded PSR keeps SVC mode.
;   - Reads: own data only. No ROM, no Tube access.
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
EnterSVC *      &16

SVCMODE *       3
IFOFF   *       &0C000000               ; I and F set: IRQ and FIQ off

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T11Q6LM Q6 v2",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T11 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T11 START ",0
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
        =       "T11 ADDR  code ",0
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
        =       "T11 EXPECT under 1 s; may end the run",0
        ALIGN
        SWI     NewLine

; --------------------------
        LDR     R12, =res
        STR     SP, [R12, #0]          ; user R13 before

        SWI     EnterSVC
        TEQP    PC, #SVCMODE+IFOFF      ; SVC, IRQ and FIQ off
        MOV     R0, R0
        STR     SP, [R12, #4]          ; the real SVC R13, saved
        ADR     R0, q6_cont             ; W = continuation + &8C000003
        ORR     R0, R0, #&8C000000
        ORR     R0, R0, #SVCMODE
        LDR     R1, =q6_w
        STR     R0, [R1]
        LDR     R2, [R1]                ; v2: check W before the LDM
        BIC     R3, R2, #&FC000003      ; its address part
        LDR     R4, =start
        CMP     R3, R4
        BLO     q6_skip                 ; below the program
        LDR     R4, =code_end
        CMP     R3, R4
        BHS     q6_skip                 ; above the program
        LDR     R4, [R3]                ; the instruction there must be
        LDR     R5, =&E1A0500F          ; MOV R5,PC (q6_cont's first)
        CMP     R4, R5
        BNE     q6_skip
        AND     R4, R2, #&FC000003      ; and its PSR part: N, I, F, SVC
        LDR     R5, =&8C000003
        CMP     R4, R5
        BNE     q6_skip
        MOV     SP, R1                  ; SVC R13 -> W
        LDMFD   SP!, {PC}^              ; the Q6 instruction
        B       q6_cont                 ; (never reached: PC is loaded)
q6_cont
        MOV     R5, PC                  ; flags and mode as loaded
        STR     R5, [R12, #8]
        STR     SP, [R12, #12]         ; SVC R13 after
        ADD     R0, R12, #16
        STMIA   R0, {SP}^              ; user R13 after, seen from SVC
        MOV     R0, R0
        LDR     SP, [R12, #4]          ; put the real SVC R13 back first
        STR     SP, [R12, #20]
        TEQP    PC, #0                  ; user mode, interrupts on
        MOV     R0, R0
        LDR     SP, [R12, #0]          ; put user R13 back
        STR     SP, [R12, #24]
        B       q6_print

; v2: W failed its check: no LDM. SVC R13 was never changed; back to
; user mode and say so.
q6_skip
        TEQP    PC, #0                  ; user mode, interrupts on
        MOV     R0, R0
        SWI     WriteS
        =       "T11 Q6   SKIPPED: the continuation word failed its check",0
        ALIGN
        SWI     NewLine
        SWI     WriteS
        =       "T11 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

q6_print

; --------------------------
        SWI     WriteS
        =       "T11 Q6   w=",0
        ALIGN
        LDR     R0, =q6_w
        BL      phex
        SWI     WriteS
        =       "user r13 before=",0
        ALIGN
        LDR     R0, [R12, #0]
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T11 Q6   pc=",0
        ALIGN
        LDR     R0, [R12, #8]
        BL      phex
        SWI     WriteS
        =       "svc r13=",0
        ALIGN
        LDR     R0, [R12, #12]
        BL      phex
        SWI     WriteS
        =       "user r13=",0
        ALIGN
        LDR     R0, [R12, #16]
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T11 Q6   restored svc r13=",0
        ALIGN
        LDR     R0, [R12, #20]
        BL      phex
        SWI     WriteS
        =       "user r13=",0
        ALIGN
        LDR     R0, [R12, #24]
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T11 DONE",0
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

        ALIGN
q6_w    &       0                       ; W, loaded by the Q6 LDM
        &       0                       ; W+4
res     &       0, 0, 0, 0, 0, 0, 0
stack   %       &200
stack_top
code_end

        END
