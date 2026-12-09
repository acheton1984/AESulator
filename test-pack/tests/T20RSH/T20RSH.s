; T20RSH v1 (18 Nov 2026) - final real-AES set, test 20: what a shift by a
; register costs, and why
;
; What it tests (results/real-aes-puzzles.md, b; docs/HARDWARE.md, facts,
; instruction cycle counts):
;   On the day, MOV R0,R1,LSL R2 cost 9 ticks (T02TIME's RSH, 152 cs), not
;   the 6 of SW p.32 (1 S + 1 S for SHIFT(Rs)); an LDR whose offset is
;   shifted by a register cost only an LDR plus 3 (T05Q4). Two explanations
;   are left (puzzles, b):
;     E1 (INF): the shift's internal cycle forecasts a non-sequential
;        cycle, so the next fetch is a full N (3 more). DS13 13.3: "Some
;        cycle control signal states have been modified" since the ARM1.
;     E2 (UNK): the ARM1 takes two internal cycles, and the fetch after is
;        fast.
;   They cost the same inside a block. They differ where the fetch after
;   a shift is the cycle after one at a block's last word: an N pays no
;   block break (HW 5.1.4, IC9: only sequential RAM cycles are fast), an S
;   does (puzzles, c).
;
; How: two parts, three runs. Timing by the host's TIME, as in T02.
;   Part 1 (b.1): T02's RSH loop, 24 copies of MOV R0,R1,LSL R3, then SUBS
;   and BNE (26 words, from a block's first word), 125700 passes, with
;   R3 = 1 (RS1, as on the day), 0 (RS0) and 31 (RS31).
;   Part 2 (b.2): a five-word loop, MOV R0,R1,LSL R2 three times (R2 = 1),
;   SUBS, BNE, 476000 passes, from three places in a 32-word block
;   (X = the next block's start):
;     IN    block + &20   nothing near a crossing
;     X16   X - 16        SUBS at X - 4
;     X24   X - 24        the loop's last word at X - 8, so the fetches of
;                         X - 4 and X are the BNE's own prefetches
;
; Prediction, from documents and the day's results only, written before
; any run. Ticks: S 3, N 6, internal 3. Block rule: a sequential RAM cycle
; costs N when the cycle before it was at a block's last word (IC9 read
; literally, puzzles c, which fits every loop of the day). Worked cs =
; n x k x 1.0492 / 200000 (refresh 9 ticks in 192, the current default,
; which fits the day's plain loops to 1 cs).
;   tag    k: E1   E2   SW p.32   worked cs: E1     E2     SW p.32
;   RS1        231  231  159                 152.3  152.3  104.9
;   RS0        231  231  159                 152.3  152.3  104.9
;   RS31       231  231  159                 152.3  152.3  104.9
;   IN          42   42   33                 104.9  104.9   82.4
;   X16         42   45   36                 104.9  112.4   89.9
;   X24         45   48   36                 112.4  119.9   89.9
;   (SW p.32 column: 6 ticks a shift and a fast fetch after it, for scale.)
; What it says:
;   RS1 about 152 again: the day's cost repeats.
;   RS0, RS31 as RS1: the cost does not depend on the amount. Anything
;     else is a new result (the table has no amount term).
;   X16 about IN and X24 dearer: E1. X16 and X24 both dearer than IN, in
;     steps of 3 ticks: E2. Anything else: neither, recorded as found.
; The program prints k and p for E1. p is without refresh (RS1: 145, &91,
; against the table's 152.3), as T23; compare d with the table.
;
; What it prints:
;   T20 RSH v1, CMD, START, ADDR, EXPECT (as in T17)
;   T20 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T17)
;   T20 DONE
;
; Safety notes (rules in aes-notes section 14, as T02 and T17):
;   - Writes: own stack and own variables only (no stores in the loops).
;     Nothing below &1000 is written.
;   - Reads: none in the loops. No ROM, no Tube access.
;   - User mode only. Ordinary encodings only: MOV with a shift by a
;     register (amounts 0, 1, 31: never 32 or more), SUBS, BNE.
;   - No SWI and no key press inside a timed loop.
;   - Does not depend on the ROM version: GetEnv, OSWORD 1 and the write
;     calls only.
;   - Expected run time: about 30 s (18 loops of 1 to 1.5 s, and printing).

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

RUNS    *       3
BODY    *       24
COUNT   *       476000

        GBLS    INSTR                   ; the instruction a TLOOP repeats

; TLOOP: one timed loop of BODY copies of INSTR, then SUBS and BNE, from a
; block's first word (as T02TIME). $k is the main prediction a pass.
        MACRO
$lab    TLOOP   $tag,$count,$k
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =buffer+&20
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

; RLOOP: the loop below, $pad bytes into a 32-word block, $count passes.
; $k is the main prediction, printed as k and p. The pad is never run.
        MACRO
$lab    RLOOP  $tag,$pad,$count,$k
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =buffer+&20
        LDR     R11, =pc_table
        MOV     R2, #1
        MOV     R9, #0
        LDR     R12, =$count
        CMP     R12, #0                 ; Z clear
        B       %F10
        ALIGN   128                     ; a 32-word block
        %       $pad
10
        MOV     R0, R1, LSL R2
        MOV     R0, R1, LSL R2
        MOV     R0, R1, LSL R2
        SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        MOV     R4, #5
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
        =       "T20 RSH v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T20 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T20 START ",0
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
        =       "T20 ADDR  code ",0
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
        =       "T20 EXPECT about 30 s; k=ticks/iteration, p=cs predicted (E1)",0
        ALIGN
        SWI     NewLine

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_rs1
        BL      run_rs0
        BL      run_rs31
        BL      run_in
        BL      run_x16
        BL      run_x24
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T20 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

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

; report_head: print "T20 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T20 R",0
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
; The timed loops.
INSTR   SETS    "MOV R0,R1,LSL R3"
run_rs1
        MOV     R3, #1
        B       rs_loop_1
run_rs0
        MOV     R3, #0
        B       rs_loop_0
run_rs31
        MOV     R3, #31
        B       rs_loop_31
rs_loop_1  TLOOP RS1,125700,231
rs_loop_0  TLOOP RS0,125700,231
rs_loop_31 TLOOP RS31,125700,231
run_in    RLOOP IN,&20,COUNT,42
run_x16   RLOOP X16,&70,COUNT,42
run_x24   RLOOP X24,&68,COUNT,45

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
pc_table &      0, 0                    ; not used here (the loop macro sets R11)
h_r14   &       0                       ; not used here
        ALIGN   128
buffer  %       128                     ; not read by the loops; R10 points into it
stack   %       &200
stack_top
code_end

        END
