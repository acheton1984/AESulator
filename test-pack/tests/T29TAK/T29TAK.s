; T29TAK v1 (2 Dec 2026) - Phase 14 real-AES set, test 29 (A6): the
; owner's assembler Tak, twenty times between two clock reads
;
; What it tests (tests/real-aes-unknowns.md, Predictions, G4; Chosen tests,
; A6):
;   G4: the short integer Taks read 1 cs less on the emulator than on the
;   board, each row inside one centisecond. Rivals (Predictions, G4):
;     (a) about 3 ticks a Tak call missing in the model (a BL each call
;         would be one form that gives it: test 27 times BL alone);
;     (b) no real difference: each row within its centisecond.
;   One run of 63,609 calls differs by 1.0 cs between them, under one step
;   of the clock; twenty runs between the same two clock reads differ by
;   20 cs.
;
; How: the routine tak below is copied unchanged from the owner's TAK1t
; source ($.AAsm.SRC.TAK1t on the Tak project disc), whose object is
; AsTAK1t on arm_tak_1, timed on the board on 15 Nov 2026 (28 cs, USER,
; results/real-aes-2026-11-15/!.Result1). Only its place is new: it starts
; at a block's first word, so its 24 words and their prefetches stay in
; one block, and the stack's top is a block's first word. The driver is
; new: three runs; each waits for TIME to tick over, calls
; tak(18, 12, 6) twenty times, reads TIME, and prints the time, the last
; result and how many of the twenty were not 7.
;
; Prediction, from documents and the day's results only, written before
; any run (INF from DOC: SW p.32's cycles, with LDM and STM 3n + 9 as the
; day's loops gave; S 3 ticks, N 6, internal 3; the block break, HW 5.1.4,
; IC9, as the day's loops fit it; refresh 9 ticks in 192; "Sizes of
; difference" in tests/real-aes-unknowns.md). Worked by hand from the
; routine below, not from any run:
;   calls a run 63,609: 15,902 that recurse, 47,707 that return at once.
;   ticks a call: one that returns 39 (STMFD 12, CMP 3, MOVLE 3, LDMLEFD
;     with R15 21); one that recurses 210 (STMFD 12, CMP 3, MOVLE and
;     LDMLEFD failing 3 each, SUB SP 3, STMFD of three 18, four BL 12 each,
;     two STR 12 each, LDMIA and LDMFD of three 18 each, LDMFD of two 15,
;     LDMFD with R15 21, and eight SUB and MOV 3 each).
;   block breaks in the stack's data: 2,068 a run, 3 ticks each (from the
;     stack's positions, its top block-aligned).
;   k = 5,206,209 ticks a run, the driver's BL (12) included; the
;     driver's other 30 ticks a run are left out (0.0002 cs).
;   cs = 20 x k x 1.0492 / 200000.
;             one run    twenty runs
;   (b)        27.31       546.2
;   (a)        28.31       566.3      (k + 3 x 63,609)
;   The board's AsTAK1t, one run, read 28 (27 to just under 29): both fit.
; What it says, against the 1 cs clock: twenty runs about 546: (b). About
; 566: (a). Anything else: recorded as found; a figure between them, a
; smaller cost a call.
; The program prints k and p for (b). p is without refresh (521, against
; the table's 546.2), as T20; compare d with the table.
;
; What it prints:
;   T29 TAK v1, about 20 s       (its name and expected time, first)
;   T29 CMD, START, ADDR         (as T20)
;   T29 R<run> TAK20 r= bad= a= w= b= n= k= p= t0= t1= d=
;     (r the last result, 7; bad how many of the 20 were not 7; n = 20)
;   T29 DONE
;
; Safety notes (as T02 and T20):
;   - User mode throughout. No TEQP, no MOVS or LDM with ^ into R15, no
;     SWI that changes mode; SetEnv is never called, so no handler is set.
;     tak's LDMFD SP!,{PC} has no ^: the PC only (DOC, SW p.24).
;   - Writes: own variables and own stack only, all inside the program's
;     image (tak needs at most 18 frames, 432 bytes; the stack is &400).
;     Nothing below &1000 is written.
;   - Reads: own stack only. No ROM, no Tube access of its own: only the
;     Executive's SWIs WriteC, WriteS, Write0, NewLine, Word (OSWORD 1, the
;     clock), GetEnv and Exit.
;   - No key presses: nothing reads the keyboard.
;   - Ends with "T29 DONE" and SWI Exit.
;   - Does not depend on the ROM version (GetEnv, OSWORD 1, write calls).
;   - Expected run time: about 20 s (three runs of 5.5 s, and printing).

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

valX    RN      R1                      ; as TAK1t
valY    RN      R2
valZ    RN      R3

WriteC  *       &00
WriteS  *       &01
Write0  *       &02
NewLine *       &03
Word    *       &07
GetEnv  *       &10
Exit    *       &11

RUNS    *       3
TAKS    *       20
K       *       5206209                 ; ticks a run, the driver's BL included

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T29 TAK v1, about 20 s",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T29 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T29 START ",0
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
        =       "T29 ADDR  code ",0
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
        =       "tak ",0
        ALIGN
        LDR     R0, =tak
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
        BL      start_timer
        MOV     R11, #TAKS              ; tak keeps R4 to R12
        MOV     R6, #0                  ; results that were not 7
tak_again
        MOV     valX, #18
        MOV     valY, #12
        MOV     valZ, #6
        BL      tak
        CMP     R0, #7
        ADDNE   R6, R6, #1
        SUBS    R11, R11, #1
        BNE     tak_again
        BL      stop_timer
        MOV     R10, R0                 ; the last result

        SWI     WriteS
        =       "T29 R",0
        ALIGN
        LDR     R0, =run_no
        LDR     R0, [R0]
        ADD     R0, R0, #"0"
        SWI     WriteC
        SWI     WriteS
        =       " TAK20 r=",0
        ALIGN
        MOV     R0, R10
        BL      phex
        SWI     WriteS
        =       "bad=",0
        ALIGN
        MOV     R0, R6
        BL      phex
        SWI     WriteS
        =       "a=",0
        ALIGN
        LDR     R0, =tak
        BL      phex
        SWI     WriteS
        =       "w=",0
        ALIGN
        MOV     R0, #24
        BL      phex
        SWI     WriteS
        =       "b=",0
        ALIGN
        LDR     R0, =stack_top
        BL      phex
        SWI     WriteS
        =       "n=",0
        ALIGN
        MOV     R0, #TAKS
        BL      phex
        SWI     WriteS
        =       "k=",0
        ALIGN
        LDR     R0, =K
        BL      phex
        SWI     WriteS
        =       "p=",0
        ALIGN
        LDR     R0, =(TAKS*K+100000)/200000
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

        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T29 DONE",0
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
; Recursive TAK function, copied unchanged from TAK1t (above).
; TAK(x = valX, y = valY, z = valZ) -> result in R0
        ALIGN   128                     ; tak starts a 32-word block
tak

        ; Stack the caller's return address
        STMFD SP!, {LR}

; print parameters
;        MOV     hVal, valX, LSL #16
;        ORR     hVal, hVal, valY, LSL #8
;        ORR     hVal, hVal, valZ
;        BL      hexer

        ; base case - return Z if X<=Y
        CMP     valX, valY
        MOVLE   R0, valZ
        LDMLEFD SP!, {PC}

        ; Stack the original values passed in
        SUB   SP, SP, #8  ; Move SP down by 2 slots for future A+B results
        STMFD SP!, {valX, valY, valZ}

        ; A = tak(x - 1, y, z)
        SUB     valX, valX, #1
        BL      tak
        STR R0, [SP, #12]   ; Store A

        ; Read (but don't remove) the original values
        LDMIA SP, {R0, valY, valZ}

        ; B = tak(y - 1, z, x)
        SUB     valX, valY, #1
        MOV     valY, valZ
        MOV     valZ, R0
        BL      tak
        STR R0, [SP, #16]   ; Store B

        ; Pop (and remove) the original values
        LDMFD SP!, {R0, valY, valZ}

        ; C = tak(z - 1, x, y)
        SUB     valX, valZ, #1
        MOV     valZ, valY
        MOV     valY, R0
        BL      tak
        MOV     valZ, R0 ; ready for final call

        ; Final call: tak(A, B, C)
        LDMFD SP!, {valX, valY}
        BL      tak

        ; Result in R0, restore and return
        LDMFD SP!, {PC}

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
        ALIGN   128
stack   %       &400                    ; its top a block's first word
stack_top
code_end

        END
