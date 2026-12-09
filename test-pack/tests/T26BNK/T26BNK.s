; T26BNK v2 (18 Nov 2026) - final real-AES set, test 26: the banks around a
; mode change, and the LDM writeback (risky: last on the disc)
;
; What it tests (results/real-aes-puzzles.md, d; docs/HARDWARE.md,
; cpu.mode_delay, cpu.ldm_user_bank, cpu.ldm_pc_wb):
; v2 (step 5.7b-fix): tests/AESTIER6-7-review.md's M1, M2 and L5 fixed.
;
;   T11MODE's two reads straight after a TEQP were &F00 and &22220E13:
;   both the OR of the old and new banks' R13 (puzzles, d). T11 then
;   stopped with SVC R13 beyond 64 MB. T11Q6LM's one run wrote back to
;   SVC R13, but the word it loaded kept SVC mode, so it can't tell "the
;   bank of the mode it runs in" from "the bank of the mode being loaded".
;
; How: one program in stages; each enters SVC (SWI EnterSVC), saves the
; real SVC and IRQ R13 and R14, sets SVC R13 = S and IRQ R13 = I, does
; its work, puts every bank back, returns to user mode and prints before
; the next stage. IRQ and FIQ are off (TEQP with I, F set) from the
; instruction after SWI EnterSVC, before any bank is touched.
; Every banked access but the deliberate ones is the fourth instruction
; after a TEQP or later. The pad P is 2 KB of the program, on a multiple
; of &800: S = P+&100, I = P+&200, T = P+&400, W = P+&700. Every value
; any rule can leave in a register (any OR included) is inside the pad.
;   D2 (d.2): from IRQ, TEQP to SVC; MOV R1,SP; MOV R2,SP; MOV R3,SP.
;   Q6I (d.5 ii): SVC R13 = W, holding the continuation + &8C000002 (N;
;     I, F set; IRQ mode); LDMFD R13!,{PC}^; then each R13 (user R13 by
;     STMIA {SP}^) and R15. W is checked first, as T11Q6LM v2: if it
;     fails, "SKIPPED". Q6S (d.5 i): the same with &8C000003 (SVC), as on
;     the day, three times.
;   D1 (d.1): D2's mirror, from SVC to IRQ. D3 (d.3): TEQP to IRQ, then
;     MOV SP,R7 (R7 = T) at once. Q10 (d.4): SVC R14 = A = &5555AAAA,
;     user R14 = B = &11110E14; LDMIA R0,{R14}^ loads C = &77770E14;
;     then SVC R13 (puzzles, d: explanation 2 of the day's spoilt SVC R13).
;
; Prediction, written before any run (P+&300 = S OR I):
;   D2     rule                          r1      r2, r3  svc     irq
;          OR for one instruction        P+&300  S       S       I
;          OR, kept in the new bank      P+&300  P+&300  P+&300  I
;          OR, kept in both              P+&300  P+&300  P+&300  P+&300
;          new bank at once              S       S       S       I
;          old bank for one instruction  I       S       S       I
;   D1     the mirror: swap S and I, and the svc and irq columns.
;   Q6I    rule                          svc     irq     usr
;          the bank of the mode it runs  W+4     I       unchanged
;          the bank of the mode loaded   W       W+4     unchanged
;          DS13 read as "the user's"     W       I       W+4
;          both                          W+4     W+4     unchanged
;          pc = &8C000002 + the continuation in every case (as on the
;          day, with mode 2); "now" = the irq column.
;   Q6S    the day: svc W+4, usr unchanged, pc &8C000003 + the
;          continuation; "now" = the svc column. The same three times,
;          or not (DS13: "most probably").
;   D3     a write in the window goes to   irq     svc
;          the new bank only                T       S
;          the old bank only                I       T
;          both                             T       T
;   Q10    the LDM ^ loads                  svc r14  usr r14  svc r13
;          the user bank (ARM2, DS87)       A        C        S
;          its own bank                     C        B        S
;          both                             C        C        S
;          neither                          A        B        S
;          On the day the user R14 was left alone: its own bank, or
;          neither. svc r13 other than S: the LDM ^ did something else
;          as well (explanation 2).
;   REAL   the saved SVC R13 (&E00 on the day, OUT11Q6), IRQ R13, R14:
;          the same after every stage (a change: a bad restore). svc r14
;          is EnterSVC's return, so it changes from stage to stage.
;
; What it prints: T26 BNK v2, CMD, START, ADDR, EXPECT (as in T17); PAD
; P=..; then one line a stage, in the order above, with its values named
; as in the tables (D2, Q6I, Q6S three times, D1, D3, Q10), each followed
; by a REAL line; then T26 DONE.
;
; Safety notes (rules in aes-notes section 14, as T11MODE and T11Q6LM):
;   - Risky: last on the disc, after a fresh boot; a fresh boot after it.
;   - Writes: own stack, own results area and the pad only. Nothing below
;     &1000. The real SVC and IRQ R13 and R14 are saved before they are
;     changed, and put back before any SWI; the saved values are printed.
;   - IRQ and FIQ off in every privileged part. No FIQ mode. No SWI and
;     no exception-causing instruction in SVC or IRQ mode. Each stage
;     returns to user mode with TEQP PC,#0 before it prints.
;   - The words loaded into R15 are the program's own continuation, with
;     I and F set; W is checked before the LDM.
;   - A stage that stops leaves the Executive's message and its prompt, as
;     on the day (OUT11); the stages before it are already printed.
;   - Not ROM-dependent: EnterSVC (SWI &16), as T11. Run time: under 1 s.

R0      RN      0
R1      RN      1
R2      RN      2
R3      RN      3
R4      RN      4
R5      RN      5
R6      RN      6
R7      RN      7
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
EnterSVC *      &16

SVCMODE *       3
IRQMODE *       2
IFOFF   *       &0C000000               ; I and F set: IRQ and FIQ off

; Offsets in the results area (res).
RS13    *       0                       ; the real SVC R13, R14
RS14    *       4
RI13    *       8                       ; the real IRQ R13, R14
RI14    *       12
U13     *       16                      ; user R13, kept while privileged
V1      *       20                      ; a stage's five values
Q10W    *       44                      ; the word Q10's LDM loads
Q10U    *       48                      ; user R14 seen from SVC
UQ      *       52                      ; user R13 seen from SVC (Q6)

; NOP3: so the next banked access is the fourth instruction after a TEQP.
        MACRO
        NOP3
        MOV     R0, R0
        MOV     R0, R0
        MOV     R0, R0
        MEND

; ENTER: from user mode (R12 = res) to SVC with IRQ and FIQ off; save
; the real banks; SVC R13 = S, IRQ R13 = I. Ends in SVC mode.
        MACRO
        ENTER
        STR     SP, [R12, #U13]
        SWI     EnterSVC
        TEQP    PC, #SVCMODE+IFOFF
        NOP3
        STR     SP, [R12, #RS13]
        STR     LR, [R12, #RS14]
        TEQP    PC, #IRQMODE+IFOFF
        NOP3
        STR     SP, [R12, #RI13]
        STR     LR, [R12, #RI14]
        LDR     SP, =pad+&200           ; IRQ R13 = I
        TEQP    PC, #SVCMODE+IFOFF
        NOP3
        LDR     SP, =pad+&100           ; SVC R13 = S
        MEND

; LEAVE: store R1-R5 at V1, put back the IRQ and SVC banks, return to
; user mode, user R13 back, R0 = 0, return.
        MACRO
        LEAVE
        ADD     R0, R12, #V1
        STMIA   R0, {R1-R5}
        TEQP    PC, #IRQMODE+IFOFF
        NOP3
        LDR     SP, [R12, #RI13]
        LDR     LR, [R12, #RI14]
        TEQP    PC, #SVCMODE+IFOFF
        NOP3
        LDR     SP, [R12, #RS13]
        LDR     LR, [R12, #RS14]
        TEQP    PC, #0                  ; user mode, interrupts on
        NOP3
        LDR     SP, [R12, #U13]
        MOV     R0, #0
        LDMFD   SP!, {PC}
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T26 BNK v2",0
        ALIGN
        SWI     NewLine
        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T26 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine
        SWI     WriteS
        =       "T26 START ",0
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
        =       "T26 ADDR  code ",0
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
        =       "T26 EXPECT under 1 s; may end the run",0
        ALIGN
        SWI     NewLine
        SWI     WriteS
        =       "T26 PAD  P=",0
        ALIGN
        LDR     R0, =pad
        BL      phex
        SWI     NewLine
        LDR     R12, =res
        BL      st_d2
        LDR     R1, =lab_0
        MOV     R2, #5
        LDR     R3, =res+V1
        BL      pst_real
        LDR     R12, =res
        LDR     R11, =&8C000002
        BL      st_q6
        LDR     R1, =lab_2
        MOV     R2, #5
        LDR     R3, =res+V1
        BL      pst_real

        MOV     R10, #3                 ; Q6S three times
q6s_again
        LDR     R12, =res
        LDR     R11, =&8C000003
        BL      st_q6
        LDR     R1, =lab_3
        MOV     R2, #5
        LDR     R3, =res+V1
        BL      pst_real
        SUBS    R10, R10, #1
        BNE     q6s_again
        LDR     R12, =res
        BL      st_d1
        LDR     R1, =lab_4
        MOV     R2, #5
        LDR     R3, =res+V1
        BL      pst_real
        LDR     R12, =res
        BL      st_d3
        LDR     R1, =lab_5
        MOV     R2, #2
        LDR     R3, =res+V1
        BL      pst_real
        LDR     R12, =res
        BL      st_q10
        LDR     R1, =lab_6
        MOV     R2, #3
        LDR     R3, =res+V1
        BL      pst_real

        SWI     WriteS
        =       "T26 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; The stages. Each is called from user mode with R12 = res, and returns
; R0 = 0 with its values at V1, or R0 = 1 if it skipped (Q6 only).

; D2: the ladder into SVC, from IRQ.
st_d2
        STMFD   SP!, {LR}
        ENTER
        TEQP    PC, #IRQMODE+IFOFF      ; to IRQ, to start from there
        NOP3
        TEQP    PC, #SVCMODE+IFOFF      ; the ladder
        MOV     R1, SP
        MOV     R2, SP
        MOV     R3, SP
        MOV     R0, R0
        MOV     R4, SP                  ; SVC R13 after
        TEQP    PC, #IRQMODE+IFOFF
        NOP3
        MOV     R5, SP                  ; IRQ R13 after
        LEAVE
        LTORG

; D1: the ladder into IRQ, from SVC (the mirror of D2).
st_d1
        STMFD   SP!, {LR}
        ENTER
        TEQP    PC, #IRQMODE+IFOFF      ; the ladder
        MOV     R1, SP
        MOV     R2, SP
        MOV     R3, SP
        MOV     R0, R0
        MOV     R5, SP                  ; IRQ R13 after
        TEQP    PC, #SVCMODE+IFOFF
        NOP3
        MOV     R4, SP                  ; SVC R13 after
        LEAVE
        LTORG

; D3: a write in the window, SVC to IRQ.
st_d3
        STMFD   SP!, {LR}
        ENTER
        LDR     R7, =pad+&400           ; T
        TEQP    PC, #IRQMODE+IFOFF
        MOV     SP, R7                  ; the write in the window
        NOP3
        MOV     R1, SP                  ; IRQ R13 after
        TEQP    PC, #SVCMODE+IFOFF
        NOP3
        MOV     R2, SP                  ; SVC R13 after
        LEAVE
        LTORG

; Q10: LDM of the user R14 from SVC, without R15.
st_q10
        STMFD   SP!, {LR}
        LDR     R0, =&77770E14          ; C, the word loaded
        STR     R0, [R12, #Q10W]
        LDR     LR, =&11110E14          ; user R14 = B
        ENTER
        LDR     LR, =&5555AAAA          ; SVC R14 = A
        ADD     R0, R12, #Q10W
        LDMIA   R0, {LR}^               ; Q10
        MOV     R0, R0
        MOV     R1, LR                  ; SVC R14 after
        ADD     R0, R12, #Q10U
        STMIA   R0, {LR}^               ; user R14, seen from SVC
        MOV     R0, R0
        LDR     R2, [R12, #Q10U]
        MOV     R3, SP                  ; SVC R13 after (expected S)
        LEAVE
        LTORG

; Q6: LDMFD R13!,{PC}^ with SVC R13 = W. R11 = the PSR part of the word
; loaded (&8C000002: IRQ mode; &8C000003: SVC mode). W is built and
; checked in user mode first (T11Q6LM v2's check).
st_q6
        STMFD   SP!, {LR}
        ADR     R0, q6_cont
        ORR     R0, R0, R11
        LDR     R1, =pad+&700           ; W
        STR     R0, [R1]
        LDR     R2, [R1]                ; check W before the LDM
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
        AND     R4, R2, #&FC000003      ; and its PSR part: R11
        CMP     R4, R11
        BNE     q6_skip
        ENTER
        LDR     SP, =pad+&700           ; SVC R13 -> W
        LDMFD   SP!, {PC}^              ; the Q6 instruction
        B       q6_cont                 ; (never reached: PC is loaded)
q6_cont
        MOV     R5, PC                  ; flags and mode as loaded
        NOP3
        MOV     R1, SP                  ; R13 of the mode now
        TEQP    PC, #IRQMODE+IFOFF
        NOP3
        MOV     R2, SP                  ; IRQ R13
        TEQP    PC, #SVCMODE+IFOFF
        NOP3
        MOV     R3, SP                  ; SVC R13
        ADD     R0, R12, #UQ
        STMIA   R0, {SP}^               ; user R13, seen from SVC
        MOV     R0, R0
        LDR     R4, [R12, #UQ]
        LEAVE
q6_skip
        SWI     WriteS
        =       "T26 Q6   SKIPPED: the word W failed its check",0
        ALIGN
        SWI     NewLine
        MOV     R0, #1
        LDMFD   SP!, {PC}
        LTORG

; pstage: if R0 = 0, print a line. R1 = its labels (the line's start,
; then one per value, each ending in 0), R2 = how many values, R3 = where
; they are. Keeps R10-R12 only.
pstage
        CMP     R0, #0
        MOVNE   PC, LR
        STMFD   SP!, {LR}
        BL      pstring
ps_next
        BL      pstring
        LDR     R0, [R3], #4
        BL      phex
        SUBS    R2, R2, #1
        BNE     ps_next
        SWI     NewLine
        LDMFD   SP!, {PC}

; pst_real: pstage (R0-R3 as there), then if R0 was 0 a REAL line.
pst_real
        STMFD   SP!, {R4, LR}
        MOV     R4, R0
        BL      pstage
        MOV     R0, R4
        LDR     R1, =lab_1
        MOV     R2, #4
        LDR     R3, =res+RS13
        BL      pstage
        LDMFD   SP!, {R4, PC}

; pstring: print the 0-ended string at R1, and step R1 past it.
pstring
        STMFD   SP!, {LR}
        MOV     R0, R1
        SWI     Write0
ps_skip
        LDRB    R0, [R1], #1
        CMP     R0, #0
        BNE     ps_skip
        LDMFD   SP!, {PC}
        LTORG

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

; Stage labels.
lab_0 =       "T26 D2   ",0,"r1=",0,"r2=",0,"r3=",0,"svc=",0,"irq=",0
        ALIGN
lab_1 =       "T26 REAL ",0,"svc r13=",0,"r14=",0,"irq r13=",0,"r14=",0
        ALIGN
lab_2 =       "T26 Q6I  ",0,"now=",0,"irq=",0,"svc=",0,"usr=",0,"pc=",0
        ALIGN
lab_3 =       "T26 Q6S  ",0,"now=",0,"irq=",0,"svc=",0,"usr=",0,"pc=",0
        ALIGN
lab_4 =       "T26 D1   ",0,"r1=",0,"r2=",0,"r3=",0,"svc=",0,"irq=",0
        ALIGN
lab_5 =       "T26 D3   ",0,"irq=",0,"svc=",0
        ALIGN
lab_6 =       "T26 Q10  ",0,"svc r14=",0,"usr r14=",0,"svc r13=",0
        ALIGN

; Data (inside the program image).
        ALIGN
res     %       64
stack   %       &200
stack_top
        ALIGN   2048
pad     %       2048                    ; the pad: S, I, T and W are in it
code_end

        END
