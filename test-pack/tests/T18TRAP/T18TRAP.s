; T18TRAP v1 (2 Nov 2026) - new real-AES test 18: what an undefined-instruction
; trap costs
;
; What it tests (notes/timing-review.md, gap 4; profile 7a, "Cycles of IRQ,
; FIQ and abort entry"):
;   No frozen program times a trap: T08UND traps once, untimed. It bears on
;   FPE speed, since every FPE instruction enters through this trap.
;
; How: three loops, each one test instruction, then SUBS and BNE (3 words),
; each starting on a 32-word block, so nothing crosses one. The handler is
; the same for TRAP and CALL, so their difference leaves the entry alone.
;   tag    test instruction                n
;   CTRL   MOV R0,R0                 1110000
;   CALL   BL und_handler             278000   as T08UND's C0: same return
;   TRAP   &EE000100, CDP p1,0,c0,c0,c0  215000   as T08UND's C1
;
; Prediction, from documents only, written before any run. Ticks: S 3, N 6.
;   SUBS 1S = 3, BNE 2S+1N = 12 (SW p.32)
;   Handler, 45: STR R14 2N = 12; MOV R7,PC 3; STR R7 12; TEQP PC,#0 3 (R15
;   not written, INF); MOV R0,R0 3; MOV PC,R9 1S + 1S+1N = 12 (SW p.32)
;   BL 2S+1N = 12 (SW p.32)
;   Trap entry 2S+1N = 12: undefined traps are "identical to supervisor
;   calls" (SW 3.6, p.30), and SWI costs 2S+1N (SW p.32)
;   Vector &04, LDR PC,UNDHAN, 2S+1N + 1S+1N = 21 (SRC, Kernel:177; SW p.32)
;   tag    k    p    sum
;   CTRL   18   100  3 + 15
;   CALL   72   100  12 + 45 + 15
;   TRAP   93   100  12 + 21 + 45 + 15
; p = n x k / 200000 cs. The board adds refresh, so real times should be at
; or above p; compare the loops with each other, not with p.
;   TRAP - CALL per pass = 21 ticks: entry costs what BL costs, as SW says.
;   TRAP - CALL per pass = 24 ticks: one more internal cycle, as DS87 9.14
;   gives an ARM2 with no coprocessor (adapted; the ARM1 has no interface).
;   TRAP as CTRL, e=0: the instruction did not trap (a result; Q5).
; To per-pass ticks: d x 200000 / n, on each loop's own d.
;
; What it prints:
;   T18 TRAP v1, CMD, START, ADDR, EXPECT (as in T01)
;   T18 VEC  &04=<word>
;   T18 ENV  und=<R4>   (SetEnv, no change: shows that no FPE is loaded, F10)
;   T18 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T02)
;   T18 LAST e=<R14 in the handler> h=<R15 in the handler>
;   T18 RESTORED und=<R4>
;   T18 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Rule 1: writes only own stack and own variables. Nothing below &1000.
;     SetEnv changes the undefined handler only, and it is put back before
;     Exit. Reads the word at &04 once. No Tube access.
;   - Rule 5: the handler stores R14 and its own R15, and goes to a fixed
;     continuation held in R9. It never works out a return from R14 (F13).
;     Its one change to the vectors is undone by SetEnv at the end.
;   - Rule 6: it uses only R7, R8 and R9. TEQP PC,#0 is followed by MOV R0,R0.
;     No SWI in the handler. R13 untouched.
;   - Rule 7: no key press while it runs.
;   - Rule 10: it may end the run, so test 19 follows it only if it ends
;     cleanly: otherwise a fresh boot first (USER, 2 Nov 2026). No FPE (F10).
;   - Encoding: the coprocessor space only (SW p.36), never Cond 011x...1xxxx.
;   - Expected run time: about 15 s (9 loops of about 1 s).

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

WORDS   *       3                       ; words in a loop
RUNS    *       3

        GBLS    INSTR                   ; the instruction a loop repeats

; TLOOP: one timed loop: INSTR, SUBS, BNE, from a block's first word. R9 is
; the fixed continuation the handler goes to.
        MACRO
$lab    TLOOP   $tag,$count,$k
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R8, =h_r14
        ADR     R9, %F20
        LDR     R12, =$count
        B       %F10
        ALIGN   128                     ; a 32-word block
10
        $INSTR
20      SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        ADR     R5, %B10
        LDR     R6, =$count
        LDR     R7, =$k
        LDR     R8, =($count*$k+100000)/200000
        BL      report_tail
        LDMFD   SP!, {PC}
        LTORG
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T18 TRAP v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T18 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T18 START ",0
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
        =       "T18 ADDR  code ",0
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
        =       "T18 EXPECT about 15 s; k=ticks/iteration, p=cs predicted",0
        ALIGN
        SWI     NewLine

; The undefined handler now: SetEnv with nothing changed returns it.
        BL      env_none
        SWI     SetEnv
        LDR     R0, =old_und
        STR     R4, [R0]
        SWI     WriteS
        =       "T18 VEC  &04=",0
        ALIGN
        MOV     R1, #0
        LDR     R0, [R1, #&04]
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T18 ENV  und=",0
        ALIGN
        LDR     R0, =old_und
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

; Install ours: R4 only.
        BL      env_none
        LDR     R4, =und_handler
        SWI     SetEnv

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_ctrl
        BL      run_call
        BL      run_trap
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T18 LAST e=",0
        ALIGN
        LDR     R0, =h_r14
        LDR     R0, [R0]
        BL      phex
        SWI     WriteS
        =       "h=",0
        ALIGN
        LDR     R0, =h_pc
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

; Put the old handler back and show it.
        BL      env_none
        LDR     R0, =old_und
        LDR     R4, [R0]
        MOV     R0, #0
        SWI     SetEnv
        BL      env_none
        SWI     SetEnv
        MOV     R8, R4
        SWI     WriteS
        =       "T18 RESTORED und=",0
        ALIGN
        MOV     R0, R8
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T18 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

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

; --------------------------
; start_timer: wait for TIME to tick over, then store it in t0.
; Keeps every register.
start_timer
        STMFD   SP!, {R0-R3, LR}
        LDR     R1, =time_buf
        MOV     R0, #1
        SWI     Word
        LDR     R3, [R1]
st_wait
        MOV     R2, R3
        MOV     R0, #1
        SWI     Word
        LDR     R3, [R1]
        CMP     R3, R2
        BEQ     st_wait
        LDR     R0, =t0
        STR     R3, [R0]
        LDMFD   SP!, {R0-R3, PC}

; stop_timer: store TIME in t1. Keeps every register.
stop_timer
        STMFD   SP!, {R0, R1, LR}
        LDR     R1, =time_buf
        MOV     R0, #1
        SWI     Word
        LDR     R0, [R1]
        LDR     R1, =t1
        STR     R0, [R1]
        LDMFD   SP!, {R0, R1, PC}

; report_head: print "T18 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T18 R",0
        ALIGN
        LDR     R0, =run_no
        LDR     R0, [R0]
        ADD     R0, R0, #"0"
        SWI     WriteC
        SWI     &100+" "
        LDMFD   SP!, {R0, PC}

; report_tail: print the rest of a loop's line.
; In: R5 loop address, R6 count, R7 ticks/iteration, R8 predicted cs.
report_tail
        STMFD   SP!, {R0-R2, LR}
        SWI     WriteS
        =       " a=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     WriteS
        =       "w=",0
        ALIGN
        MOV     R0, #WORDS
        BL      phex
        SWI     WriteS
        =       "b=",0
        ALIGN
        LDR     R0, =buffer
        BL      phex
        SWI     WriteS
        =       "n=",0
        ALIGN
        MOV     R0, R6
        BL      phex
        SWI     WriteS
        =       "k=",0
        ALIGN
        MOV     R0, R7
        BL      phex
        SWI     WriteS
        =       "p=",0
        ALIGN
        MOV     R0, R8
        BL      phex
        SWI     WriteS
        =       "t0=",0
        ALIGN
        LDR     R1, =t0
        LDR     R0, [R1]
        BL      phex
        SWI     WriteS
        =       "t1=",0
        ALIGN
        LDR     R2, =t1
        LDR     R0, [R2]
        BL      phex
        SWI     WriteS
        =       "d=",0
        ALIGN
        LDR     R0, [R2]
        LDR     R1, [R1]
        SUB     R0, R0, R1
        BL      phex
        SWI     NewLine
        LDMFD   SP!, {R0-R2, PC}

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
; The handler, on a block's first word. Entered from the vector at &04 in
; SVC mode with the raw R14, or by BL in user mode. R7 to R9 only, no SWI,
; R13 untouched. It goes to R9, never to a value from R14 (rule 5, F13).
        ALIGN   128
und_handler
        STR     LR, [R8]                ; raw R14
        MOV     R7, PC                  ; R15 here: PC with mode, flags
        STR     R7, [R8, #4]
        TEQP    PC, #0                  ; user mode, interrupts on
        MOV     R0, R0                  ; no banked register next (rule 6)
        MOV     PC, R9                  ; the fixed continuation

; --------------------------
; The timed loops.
INSTR   SETS    "MOV R0,R0"
run_ctrl  TLOOP CTRL,1110000,18
INSTR   SETS    "BL und_handler"
run_call  TLOOP CALL,278000,72
INSTR   SETS    "&       &EE000100"
run_trap  TLOOP TRAP,215000,93

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
h_r14   &       0
h_pc    &       0
old_und &       0
buffer  %       128                     ; not used by the loops; report_tail prints its address
stack   %       &200
stack_top
code_end

        END
