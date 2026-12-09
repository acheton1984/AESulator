; T34SEC v1 (3 Dec 2026) - closing real-AES set (AESTIER9), test 34: the banks
; just after a mode change, read in an instruction's second cycle (risky:
; second last on the disc)
;
; What it settles (results/closing-round-analysis.md, row S6; docs/HARDWARE.md,
; section 9 and 7a, "Reach of the mode-change delay"; docs/ship/arm1-and-aes.md,
; B6):
;   In the instruction just after a mode change, a read of a banked register
;   gives the OR of the old and new banks' registers, kept in the new bank
;   (the real AES, 2 Dec 2026: test 26 D1 to D3). Every read tried was in
;   the instruction's first cycle. AESulator gives the OR only there; a read
;   in the second cycle (Rm, and Rn, of a data-processing instruction with
;   a register-specified shift) sees the new bank alone (INF, DS87 6.3.5,
;   9.2, adapted). Not tested: B6's "Not tested".
;
; How: T26's stages, unchanged: ENTER, the ladder from IRQ to SVC, LEAVE,
; with IRQ and FIQ off, S = P+&100 (SVC R13), I = P+&200 (IRQ R13), R6 = 0:
;     X0  T26's D2 again, the control: MOV R1,SP; MOV R2,SP; MOV R3,SP
;     X1  MOV R1,SP,LSL R6;            MOV R2,SP; MOV R3,SP   (SP as Rm)
;     X2  ADD R1,SP,R6,LSL R6;         MOV R2,SP; MOV R3,SP   (SP as Rn)
;   then SVC R13 and IRQ R13, each read four instructions after a TEQP.
;   R6 is not banked, and the shift by 0 changes nothing.
;
; The rivals, and what each predicts (predictions written before any run;
; P+&300 = S OR I):
;   X0   the board, 2 Dec (test 26 D2)    r1, r2, r3, svc P+&300; irq I
;   X1   rule                              r1      r2, r3, svc   irq
;        A the OR in the first cycle only  S       S             I
;          (AESulator)
;        B the OR for every read in the    P+&300  P+&300        I
;          instruction, kept in the new
;          bank
;        C the second cycle reads the      I       S             I
;          old bank
;   X2   as X1, with SP as Rn: A gives S; B gives P+&300 (as if Rn were
;        read in the first cycle, as it is without a shift); C gives I.
;   REAL the saved SVC R13, IRQ R13 and R14 the same after every stage (as
;        T26; svc r14 is EnterSVC's return, so it may change).
;   Any other value: a result. An X0 other than the board's 2 Dec values:
;   this run differs from that one, and X1 and X2 are read against it.
;
; What it prints: T34 SEC v1, CMD, START, ADDR, EXPECT (as in T26); PAD
; P=..; then one line a stage (X0, X1, X2) with r1= r2= r3= svc= irq=,
; each followed by a REAL line; then T34 DONE.
;
; Safety notes (rules in aes-notes section 14, as T26, which ran on the
; board on 2 Dec 2026 with the same ENTER and LEAVE):
;   - Risky: second last on the disc, after a fresh boot; a fresh boot
;     after it.
;   - Writes: own stack, own results area and the pad only. Nothing below
;     &1000. The real SVC and IRQ R13 and R14 are saved before they are
;     changed, and put back before any SWI; the saved values are printed.
;   - IRQ and FIQ off in every privileged part. No FIQ mode. No SWI and
;     no exception-causing instruction in SVC or IRQ mode. Each stage
;     returns to user mode with TEQP PC,#0 before it prints. No LDM with
;     ^ and no load into R15 (T26's Q6 and Q10 are not here).
;   - No Tube access, no region 10.
;   - May it stop the board? It could, as T26 could: a stage that stops
;     leaves the Executive's message and its prompt; the stages before it
;     are already printed.
;   - Not ROM-dependent: EnterSVC (SWI &16), as T26. Run time: under 1 s.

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
        =       "T34 SEC v1",0
        ALIGN
        SWI     NewLine
        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T34 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine
        SWI     WriteS
        =       "T34 START ",0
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
        =       "T34 ADDR  code ",0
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
        =       "T34 EXPECT under 1 s; may end the run",0
        ALIGN
        SWI     NewLine
        SWI     WriteS
        =       "T34 PAD  P=",0
        ALIGN
        LDR     R0, =pad
        BL      phex
        SWI     NewLine
        LDR     R12, =res
        BL      st_x0
        LDR     R1, =lab_0
        MOV     R2, #5
        LDR     R3, =res+V1
        BL      pst_real
        LDR     R12, =res
        BL      st_x1
        LDR     R1, =lab_2
        MOV     R2, #5
        LDR     R3, =res+V1
        BL      pst_real
        LDR     R12, =res
        BL      st_x2
        LDR     R1, =lab_3
        MOV     R2, #5
        LDR     R3, =res+V1
        BL      pst_real

        SWI     WriteS
        =       "T34 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; The stages. Each is called from user mode with R12 = res, and returns
; R0 = 0 with its values at V1, or R0 = 1 if it skipped (Q6 only).

; X0: T26's D2, unchanged: the ladder into SVC, from IRQ.
st_x0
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

; X1: the ladder into SVC, from IRQ, with SP read as Rm of a register
; shift (by R6 = 0).
st_x1
        STMFD   SP!, {LR}
        ENTER
        MOV     R6, #0
        TEQP    PC, #IRQMODE+IFOFF      ; to IRQ, to start from there
        NOP3
        TEQP    PC, #SVCMODE+IFOFF      ; the ladder
        MOV     R1, SP, LSL R6          ; SP as Rm, read in the second cycle
        MOV     R2, SP
        MOV     R3, SP
        MOV     R0, R0
        MOV     R4, SP                  ; SVC R13 after
        TEQP    PC, #IRQMODE+IFOFF
        NOP3
        MOV     R5, SP                  ; IRQ R13 after
        LEAVE
        LTORG

; X2: as X1, with SP as Rn.
st_x2
        STMFD   SP!, {LR}
        ENTER
        MOV     R6, #0
        TEQP    PC, #IRQMODE+IFOFF      ; to IRQ, to start from there
        NOP3
        TEQP    PC, #SVCMODE+IFOFF      ; the ladder
        ADD     R1, SP, R6, LSL R6      ; SP as Rn, with a register shift
        MOV     R2, SP
        MOV     R3, SP
        MOV     R0, R0
        MOV     R4, SP                  ; SVC R13 after
        TEQP    PC, #IRQMODE+IFOFF
        NOP3
        MOV     R5, SP                  ; IRQ R13 after
        LEAVE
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
lab_0 =       "T34 X0   ",0,"r1=",0,"r2=",0,"r3=",0,"svc=",0,"irq=",0
        ALIGN
lab_1 =       "T34 REAL ",0,"svc r13=",0,"r14=",0,"irq r13=",0,"r14=",0
        ALIGN
lab_2 =       "T34 X1   ",0,"r1=",0,"r2=",0,"r3=",0,"svc=",0,"irq=",0
        ALIGN
lab_3 =       "T34 X2   ",0,"r1=",0,"r2=",0,"r3=",0,"svc=",0,"irq=",0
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
