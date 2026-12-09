; T11MODE v1 (25 Oct 2026) - real-AES test 11: modes and banking (SVC, IRQ)
;
; What it tests (aes-notes section 14, test 11; items 17, 18, 30; quirks
; Q9, Q10; review F14, F25):
;   That R13 and R14 are banked between user, SVC and IRQ modes; what the
;   instruction straight after a mode-changing TEQP sees (SW 2.2.3: "If
;   this instruction attempts to access any of registers R10-R14, it will
;   use the wrong one"); and Q10, LDM of a user-bank register from a
;   privileged mode without R15 (DS13: does not exist on the ARM1; what
;   it does instead is UNK).
;   The FIQ bank is left out (overseer, 25 Oct 2026): the Executive uses
;   it for Tube transfers. So Q9 (the size of the FIQ bank) stays UNK.
;
; How: user R13, R14 are noted (R14 set to &11110E14 first). EnterSVC
; (SWI &16) gives SVC mode; at once TEQP PC,#3+&0C000000 turns IRQ and
; FIQ off, and they stay off until the final TEQP PC,#0. In SVC:
;   - SVC R13, R14 and R15 are read; user R13, R14 are read by STM ^.
;   - TEQP to IRQ mode; the very next instruction reads R13 (IDLY), then,
;     after a MOV R0,R0, the IRQ R13, R14 and R15 are read and saved.
;   - IRQ R13, R14 are set to &22220213, &22220214; TEQP back to SVC; the
;     next instruction reads R13 (SDLY); SVC R13, R14 read again.
;   - TEQP to IRQ: R13, R14 read back (the test values), then the saved
;     originals are put back. TEQP to SVC.
;   - Q10: SVC R14 is set to &5555AAAA; LDMIA (word &77770E14),{R14}^;
;     then SVC R14 and (by STM ^) user R14 are read.
;   - TEQP PC,#0: user mode, interrupts on; R15, R13, R14 are read; user
;     R13 is put back from its saved value.
; Then, in user mode, everything is printed.
;
; Expected (DOC unless marked):
;   - SVC R13 = the Executive's SVC stack; IRQ R13 = its IRQ stack (SRC:
;     both set at boot); R15 in SVC ends in 3, in IRQ in 2, with I and F
;     set (&0C000000); after TEQP PC,#0, mode 0 with I, F clear.
;   - UV13, UV14 = the user values (STM ^ stores the user bank; DS87).
;   - S13B = S13A and S14B = S14A (changing the IRQ bank leaves SVC's).
;   - I13T, I14T = &22220213, &22220214 (the IRQ bank holds them).
;   - IDLY, SDLY: UNK. SW 2.2.3 (pp.17-18): "There is a one clock-cycle
;     delay in mode change instructions ... If this instruction attempts
;     to access any of registers R10-R14, it will use the wrong one
;     because re-mapping has taken place." and then "A no-operation
;     instruction such as BNV should be given to the processor to allow
;     the re-mapping to take place before using R10-R14." The two
;     sentences pull different ways; the overseer reads the advice as
;     meaning the next instruction still sees the OLD bank (INF). The
;     board decides. No emulator result is a prediction (MAME shows the
;     new bank).
;   - Q10 (DS13: no user-bank LDM on the ARM1): if the ARM1 loads its own
;     bank, Q10S = &77770E14 and Q10U = &11110E14; the ARM2 behaviour
;     (user bank) gives Q10S = &5555AAAA and Q10U = &77770E14. Other
;     outcomes are recorded as found.
;   - U13B = U13A; U14B = &11110E14 (or &77770E14 if Q10 loaded the user
;     bank).
;
; What it prints:
;   T11MODE MODES v1, T11 CMD, START, ADDR, EXPECT (as in T01)
;   T11 USR  r13=.. r14=..                 (before)
;   T11 SVC  pc=.. r13=.. r14=.. user r13=.. r14=.. (by STM ^)
;   T11 IRQ  delay r13=.. then r13=.. r14=.. pc=..
;   T11 SVC  delay r13=.. then r13=.. r14=..   (after the IRQ bank changed)
;   T11 IRQ  test r13=.. r14=..            (read back)
;   T11 Q10  svc r14=.. user r14=..        (after LDMIA {R14}^)
;   T11 USR  pc=.. r13=.. r14=..           (after TEQP PC,#0)
;   T11 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and own results area only. Nothing below &1000.
;   - Privileged part: IRQ and FIQ off throughout (TEQP with I, F set);
;     no SWI and no exception-causing instruction in SVC or IRQ mode
;     (F14); the Executive's SVC R13 is only read, never written; the
;     IRQ R13, R14 are saved before they are changed and put back before
;     leaving; MOV R0,R0 after each mode change except where the next
;     instruction is the deliberate delay read (a read only). No FIQ
;     mode. Returns to user mode with TEQP PC,#0 before any SWI.
;   - Reads: own data only. No ROM, no Tube access.
;   - Run with a fresh boot afterwards (test plan).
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
IRQMODE *       2
IFOFF   *       &0C000000               ; I and F set: IRQ and FIQ off
SENT    *       &DEADBEEF

; Offsets in the results area (res).
U13A    *       0                       ; user R13 before
U14A    *       4                       ; user R14 before
PCSVC   *       8                       ; R15 read in SVC
S13A    *       12                      ; SVC R13 (the Executive's)
S14A    *       16                      ; SVC R14 after EnterSVC
UV13    *       20                      ; user R13, R14 seen from SVC by STM ^
UV14    *       24
IDLY    *       28                      ; R13 read in the instruction after TEQP to IRQ
I13     *       32                      ; IRQ R13, R14 (the Executive's)
I14     *       36
PCIRQ   *       40                      ; R15 read in IRQ
SDLY    *       44                      ; R13 read in the instruction after TEQP back to SVC
S13B    *       48                      ; SVC R13, R14 after the IRQ bank was changed
S14B    *       52
I13T    *       56                      ; IRQ R13, R14 read back after setting test values
I14T    *       60
Q10W    *       64                      ; word loaded by LDMIA {R14}^ (preset)
Q10S    *       68                      ; SVC R14 after it
Q10U    *       72                      ; user R14 after it, seen by STM ^
PCUSR   *       76                      ; R15 read after TEQP PC,#0
U13B    *       80                      ; user R13, R14 after
U14B    *       84
NRES    *       22                      ; words

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T11MODE MODES v1",0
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
        =       "T11 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; --------------------------
        LDR     R12, =res
        LDR     R0, =SENT               ; preset the Q10 words
        STR     R0, [R12, #Q10U]
        LDR     R0, =&77770E14
        STR     R0, [R12, #Q10W]
        LDR     LR, =&11110E14         ; known user R14
        STR     SP, [R12, #U13A]
        STR     LR, [R12, #U14A]

        SWI     EnterSVC
        TEQP    PC, #SVCMODE+IFOFF      ; SVC, IRQ and FIQ off
        MOV     R0, R0
        MOV     R5, PC
        STR     R5, [R12, #PCSVC]
        STR     SP, [R12, #S13A]       ; read only: the Executive's stack
        STR     LR, [R12, #S14A]
        ADD     R0, R12, #UV13
        STMIA   R0, {SP, LR}^         ; user bank, seen from SVC
        MOV     R0, R0

        TEQP    PC, #IRQMODE+IFOFF      ; to IRQ mode
        MOV     R1, SP                 ; the delay read (read only)
        MOV     R0, R0
        STR     R1, [R12, #IDLY]
        STR     SP, [R12, #I13]        ; the Executive's IRQ R13, R14
        STR     LR, [R12, #I14]
        MOV     R5, PC
        STR     R5, [R12, #PCIRQ]
        LDR     SP, =&22220213         ; test values (originals saved)
        LDR     LR, =&22220214

        TEQP    PC, #SVCMODE+IFOFF      ; back to SVC
        MOV     R4, SP                 ; the delay read (read only)
        MOV     R0, R0
        STR     R4, [R12, #SDLY]
        STR     SP, [R12, #S13B]
        STR     LR, [R12, #S14B]

        TEQP    PC, #IRQMODE+IFOFF      ; to IRQ again
        MOV     R0, R0
        STR     SP, [R12, #I13T]
        STR     LR, [R12, #I14T]
        LDR     SP, [R12, #I13]        ; put the originals back
        LDR     LR, [R12, #I14]

        TEQP    PC, #SVCMODE+IFOFF      ; SVC
        MOV     R0, R0
        LDR     LR, =&5555AAAA         ; Q10: SVC R14 marker
        ADD     R0, R12, #Q10W
        LDMIA   R0, {LR}^              ; user-bank load without R15
        MOV     R0, R0
        STR     LR, [R12, #Q10S]
        ADD     R0, R12, #Q10U
        STMIA   R0, {LR}^              ; user R14, seen from SVC
        MOV     R0, R0

        TEQP    PC, #0                  ; user mode, interrupts on
        MOV     R0, R0
        MOV     R5, PC
        STR     R5, [R12, #PCUSR]
        STR     SP, [R12, #U13B]
        STR     LR, [R12, #U14B]
        LDR     SP, [R12, #U13A]       ; user R13 back, whatever happened

; --------------------------
; Print (user mode).
        SWI     WriteS
        =       "T11 USR  r13=",0
        ALIGN
        LDR     R0, [R12, #U13A]
        BL      phex
        SWI     WriteS
        =       "r14=",0
        ALIGN
        LDR     R0, [R12, #U14A]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T11 SVC  pc=",0
        ALIGN
        LDR     R0, [R12, #PCSVC]
        BL      phex
        SWI     WriteS
        =       "r13=",0
        ALIGN
        LDR     R0, [R12, #S13A]
        BL      phex
        SWI     WriteS
        =       "r14=",0
        ALIGN
        LDR     R0, [R12, #S14A]
        BL      phex
        SWI     WriteS
        =       "user r13=",0
        ALIGN
        LDR     R0, [R12, #UV13]
        BL      phex
        SWI     WriteS
        =       "r14=",0
        ALIGN
        LDR     R0, [R12, #UV14]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T11 IRQ  delay r13=",0
        ALIGN
        LDR     R0, [R12, #IDLY]
        BL      phex
        SWI     WriteS
        =       "then r13=",0
        ALIGN
        LDR     R0, [R12, #I13]
        BL      phex
        SWI     WriteS
        =       "r14=",0
        ALIGN
        LDR     R0, [R12, #I14]
        BL      phex
        SWI     WriteS
        =       "pc=",0
        ALIGN
        LDR     R0, [R12, #PCIRQ]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T11 SVC  delay r13=",0
        ALIGN
        LDR     R0, [R12, #SDLY]
        BL      phex
        SWI     WriteS
        =       "then r13=",0
        ALIGN
        LDR     R0, [R12, #S13B]
        BL      phex
        SWI     WriteS
        =       "r14=",0
        ALIGN
        LDR     R0, [R12, #S14B]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T11 IRQ  test r13=",0
        ALIGN
        LDR     R0, [R12, #I13T]
        BL      phex
        SWI     WriteS
        =       "r14=",0
        ALIGN
        LDR     R0, [R12, #I14T]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T11 Q10  svc r14=",0
        ALIGN
        LDR     R0, [R12, #Q10S]
        BL      phex
        SWI     WriteS
        =       "user r14=",0
        ALIGN
        LDR     R0, [R12, #Q10U]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T11 USR  pc=",0
        ALIGN
        LDR     R0, [R12, #PCUSR]
        BL      phex
        SWI     WriteS
        =       "r13=",0
        ALIGN
        LDR     R0, [R12, #U13B]
        BL      phex
        SWI     WriteS
        =       "r14=",0
        ALIGN
        LDR     R0, [R12, #U14B]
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
res     %       NRES*4
stack   %       &200
stack_top
code_end

        END
