; T23LONG v1 (18 Nov 2026) - final real-AES set, test 23: ten-second loops,
; for refresh and for the trap's missing tick
;
; What it tests (results/real-aes-puzzles.md, the timing table and the
; closing list; docs/HARDWARE.md, time.refresh_period, time.refresh_cost,
; 7a "Cycles of IRQ, FIQ and abort entry"):
;   The day's 1 s loops fit refresh at 9 ticks in 192 (k x 1.0492) to
;   1 cs, about 1%. Ten times as long reads the ratio to about 0.1%. And
;   T18TRAP's TRAP loop read 103 cs on all three runs, one tick a pass
;   under its 93: can't tell why (puzzles). Here each loop runs 10 s.
;
; How: four loops, two runs, each about 10.5 s. Timing by TIME, as T02.
;     MOV   T02's MOV loop: 24 x MOV R0,R0, SUBS, BNE      2300000 passes
;     B     T02's B loop: 24 x B to the next word, ...      660000 passes
;     CALL  T18's: BL und_handler, SUBS, BNE               2780000 passes
;     TRAP  T18's: &EE000100 (CDP p1), SUBS, BNE           2150000 passes
;   CALL and TRAP use T18's handler, installed with SetEnv and put back
;   before the end, exactly as T18TRAP does (which ran on the day).
;
; Prediction, written before any run. Ticks as T02 and T18: k = 87, 303,
; 72, 93. Worked cs = n x k x f / 200000, f the refresh factor.
;   tag    k    f = 1.0492 (9 in 192)   per 0.1% of f
;   MOV    87   1049.7                  1.0
;   B      303  1049.1                  1.0
;   CALL   72   1050.0                  1.0
;   TRAP   93   1048.9                  1.0
; What it says:
;   MOV, B and CALL alike, near 1050: f = 1.0492 holds to 0.1% (each cs
;     off is 0.1% of f). All three alike but elsewhere: f is that d x
;     200000 / (n x k). They differ from each other: f is not one ratio.
;   TRAP: k = 93 gives 1048.9; k = 92, 1037.6; k = 91, 1026.3. On the
;     day, 91.3 to 92.2 ticks a pass. TRAP - CALL in ticks a pass, with f
;     from the other three: 21 (2S + 1N, SW p.32), or something else.
; The program prints k and p (without refresh) as T18.
;
; What it prints:
;   T23 LONG v1, CMD, START, ADDR, EXPECT (as in T17)
;   T23 VEC  &04=<word>
;   T23 ENV  und=<R4>
;   T23 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T17)
;   T23 LAST e=<R14 in the handler> h=<R15 in the handler>
;   T23 RESTORED und=<R4>
;   T23 DONE
;
; Safety notes (rules in aes-notes section 14, as T02 and T18):
;   - Writes: own stack and own variables only. Nothing below &1000.
;     SetEnv changes the undefined handler only, and it is put back before
;     Exit. Reads the word at &04 once. No Tube access.
;   - The handler is T18's: it stores R14 and its own R15 and goes to a
;     fixed continuation held in R9. It uses only R7, R8 and R9; TEQP
;     PC,#0 is followed by MOV R0,R0; no SWI; R13 untouched.
;   - Encoding: the coprocessor space only (SW p.36). No FPE.
;   - No key press while it runs. No SWI inside a timed loop.
;   - Does not depend on the ROM version: SetEnv returns the handler in
;     use, whatever it is.
;   - Expected run time: about 90 s (8 loops of about 10.5 s). The screen
;     is still for 10 s at a time: that is normal.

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

RUNS    *       2
BODY    *       24

        GBLS    INSTR                   ; the instruction a TLOOP repeats

; TLOOP: one timed loop of BODY copies of INSTR, then SUBS and BNE, from a
; block's first word (as T02TIME). $k is the main prediction a pass.
        MACRO
$lab    TLOOP   $tag,$count,$k
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =buffer+&20
        LDR     R8, =h_r14
        ADR     R9, %F30
        LDR     R12, =$count
        CMP     R12, #0                 ; Z clear
        B       %F10
        ALIGN   128                     ; loop starts a 32-word block
10
        LCLA    i
i       SETA    0
        WHILE   i < BODY
        $INSTR
20                                      ; target for "B %F20" (B loop)
i       SETA    i+1
        WEND
30      SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        MOV     R4, #BODY+2
        ADR     R5, %B10
        LDR     R6, =$count
        LDR     R7, =$k
        LDR     R8, =($count*$k+100000)/200000
        BL      report_tail
        LDMFD   SP!, {PC}
        LTORG
        MEND

; SLOOP: T18's loop: INSTR, SUBS, BNE, from a block's first word. R9 is
; the fixed continuation the handler goes to.
        MACRO
$lab    SLOOP   $tag,$count,$k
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
        MOV     R4, #3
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
        =       "T23 LONG v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T23 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T23 START ",0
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
        =       "T23 ADDR  code ",0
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
        =       "T23 EXPECT about 90 s; k=ticks/iteration, p=cs predicted",0
        ALIGN
        SWI     NewLine

; The undefined handler now: SetEnv with nothing changed returns it.
        BL      env_none
        SWI     SetEnv
        LDR     R0, =old_und
        STR     R4, [R0]
        SWI     WriteS
        =       "T23 VEC  &04=",0
        ALIGN
        MOV     R1, #0
        LDR     R0, [R1, #&04]
        BL      phex
        SWI     NewLine
        SWI     WriteS
        =       "T23 ENV  und=",0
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
        BL      run_mov
        BL      run_b
        BL      run_call
        BL      run_trap
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T23 LAST e=",0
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
        =       "T23 RESTORED und=",0
        ALIGN
        MOV     R0, R8
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T23 DONE",0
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

; report_head: print "T23 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T23 R",0
        ALIGN
        LDR     R0, =run_no
        LDR     R0, [R0]
        ADD     R0, R0, #"0"
        SWI     WriteC
        SWI     &100+" "
        LDMFD   SP!, {R0, PC}

; report_tail: print the rest of a loop's line.
; In: R4 loop words, R5 loop address, R6 count, R7 ticks/iteration,
; R8 predicted cs.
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
        MOV     R0, R4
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
; The handler, on a block's first word (T18's). Entered from the vector at
; &04 in SVC mode with the raw R14, or by BL in user mode. R7 to R9 only,
; no SWI, R13 untouched. It goes to R9, never to a value from R14.
        ALIGN   128
und_handler
        STR     LR, [R8]                ; raw R14
        MOV     R7, PC                  ; R15 here: PC with mode, flags
        STR     R7, [R8, #4]
        TEQP    PC, #0                  ; user mode, interrupts on
        MOV     R0, R0                  ; no banked register next
        MOV     PC, R9                  ; the fixed continuation

; --------------------------
; The timed loops.
INSTR   SETS    "MOV R0,R0"
run_mov   TLOOP MOV,2300000,87
INSTR   SETS    "B %F20"                ; branch to the next instruction
run_b     TLOOP B,660000,303
INSTR   SETS    "BL und_handler"
run_call  SLOOP CALL,2780000,72
INSTR   SETS    "&       &EE000100"
run_trap  SLOOP TRAP,2150000,93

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
        ALIGN   128
buffer  %       128                     ; not used by the loops; report_tail prints its address
stack   %       &200
stack_top
code_end

        END
