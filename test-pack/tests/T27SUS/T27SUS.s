; T27SUS v1 (2 Dec 2026) - Phase 14 real-AES set, test 27 (A1): ARM BASIC's
; three suspect forms, each in its own loop, from two places in a block
;
; What it tests (tests/real-aes-unknowns.md, Predictions, G2; Chosen tests,
; A1):
;   G2: ARM BASIC runs 0.9% to 1.6% fast on the emulator; in ClockSp's
;   Integer REPEAT line each pass is 44 to 84 ticks short of the board's.
;   The rivals (Predictions, G2), each one more S cycle every time the
;   form runs:
;     (a) BL;  (b) TEQ;  (c) a load whose offset moves its base,
;     LDRB R0,[R10],#1 (test 3 timed offset 0 only: 105 cs, as the model);
;     (d) a cost that comes only some of the time, by placement in a block
;         (UNK which);
;     the model: none of these, every form as SW p.32 gives it.
;   Also G4's (a), 3 ticks a Tak call, if it is a BL; and G5, as G2.
;   (e), a form not yet named, is test 28's.
;
; How: three runs; each run times six loops. Timing by the host's TIME,
; as in T02. Each loop is T02's shape: 24 copies of one form, then SUBS
; and BNE; the LDRB loop has one SUB more, to put R10 back, so it reads
; only its own 24 bytes. Two places for each, both inside one 32-word
; block, where the model gives the same cost:
;     P0   the loop from a block's first word (as T02)
;     P3   the loop from the block's fourth word (&0C in)
;   No fetch, and no prefetch after the BNE, reaches the next block from
;   either place (the longest loop, 27 words from word 3, ends its
;   prefetches at word 31), so the block break (HW 5.1.4, IC9) adds
;   nothing to either.
;     BL     BL %F20, each to the next word (as T02's B loop)
;     TEQ    TEQ R0,#0
;     LDRB   LDRB R0,[R10],#1, then SUB R10,R10,#24
;
; Prediction, from documents and the day's results only, written before
; any run (INF from DOC: SW p.32's cycles, S 3 ticks, N 6, internal 3;
; refresh 9 ticks in 192, the day's plain loops' fit; "Sizes of
; difference" in tests/real-aes-unknowns.md):
;   k = 24 x c + 15 (SUBS 3, BNE 12), + 3 for the LDRB loop's SUB.
;   cs = n x k x 1.0492 / 200000.
;   Under the form's own rival, 24 more S cycles a pass: k + 72.
;   tag      n      c    k: model  rival    cs: model  rival
;   BL      66000   12       303    375          104.9  129.8   (a)
;   TEQ    230000    3        87    159          105.0  191.8   (b)
;   LDRB    65400   12       306    378          105.0  129.7   (c)
;   P0 and P3 alike under the model and under (a), (b), (c). Under (d)
;   they differ, by an amount UNK.
; What it says, against the 1 cs clock (a reading d means d - 1 to just
; under d + 1):
;   BL about 130: (a). TEQ about 192: (b). LDRB about 130: (c).
;   All about 105: none of the three, at one cycle every time.
;   P0 and P3 apart by 3 cs or more in any form: (d) for that form.
;   Anything else: recorded as found.
; The program prints k and p for the model. p is without refresh (BL:
; 100, against the table's 104.9), as T20; compare d with the table.
;
; What it prints:
;   T27 SUS v1, about 20 s       (its name and expected time, first)
;   T27 CMD, START, ADDR         (as T20)
;   T27 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T20)
;   T27 DONE
;
; Safety notes (as T02 and T20):
;   - User mode throughout. No TEQP, no MOVS or LDM with ^ into R15, no
;     SWI that changes mode; SetEnv is never called, so no handler is set.
;   - Writes: own variables and own stack only, all inside the program's
;     image; the loops store nothing. Nothing below &1000 is written.
;   - Reads: the LDRB loop reads its own buffer only (buffer + &20 to
;     + &37). No ROM, no Tube access of its own: only the Executive's
;     SWIs WriteC, WriteS, Write0, NewLine, Word (OSWORD 1, the clock),
;     GetEnv and Exit.
;   - No key presses: nothing reads the keyboard.
;   - Ends with "T27 DONE" and SWI Exit.
;   - Does not depend on the ROM version: GetEnv, OSWORD 1 and the write
;     calls only.
;   - Expected run time: about 20 s (18 loops of 1.0 to 1.9 s, and
;     printing); about 27 s if every rival held.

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

RUNS    *       3
BODY    *       24

        GBLS    INSTR                   ; the instruction a TLOOP repeats
        GBLS    FIX                     ; the instruction after the copies, if any

; TLOOP: BODY copies of INSTR, then $nfix copies (0 or 1) of FIX, then SUBS
; and BNE, from $padw words into a 32-word block. R10 starts at $r10. $k is
; the model's ticks a pass. The pad is never run.
        MACRO
$lab    TLOOP   $tag,$count,$k,$r10,$padw,$nfix
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =$r10
        LDR     R12, =$count
        CMP     R12, #0                 ; Z clear
        B       %F10
        ALIGN   128                     ; a 32-word block
        LCLA    i
i       SETA    0
        WHILE   i < $padw
        &       0                       ; pad, never run
i       SETA    i+1
        WEND
10
i       SETA    0
        WHILE   i < BODY
        $INSTR
20                                      ; target for "BL %F20"
i       SETA    i+1
        WEND
i       SETA    0
        WHILE   i < $nfix
        $FIX
i       SETA    i+1
        WEND
        SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        MOV     R4, #BODY+2+$nfix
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
        =       "T27 SUS v1, about 20 s",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T27 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T27 START ",0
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
        =       "T27 ADDR  code ",0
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

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_bl0
        BL      run_bl3
        BL      run_teq0
        BL      run_teq3
        BL      run_ldrb0
        BL      run_ldrb3
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T27 DONE",0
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

; report_head: print "T27 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T27 R",0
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
INSTR   SETS    "BL %F20"               ; a call to the next word
run_bl0   TLOOP BL0,66000,303,buffer+&20,0,0
run_bl3   TLOOP BL3,66000,303,buffer+&20,3,0
INSTR   SETS    "TEQ R0,#0"
run_teq0  TLOOP TEQ0,230000,87,buffer+&20,0,0
run_teq3  TLOOP TEQ3,230000,87,buffer+&20,3,0
INSTR   SETS    "LDRB R0,[R10],#1"
FIX     SETS    "SUB R10,R10,#24"
run_ldrb0 TLOOP LDRB0,65400,306,buffer+&20,0,1
run_ldrb3 TLOOP LDRB3,65400,306,buffer+&20,3,1

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
        ALIGN   128
buffer  %       128                     ; the LDRB loop reads buffer + &20 to + &37
stack   %       &200
stack_top
code_end

        END
