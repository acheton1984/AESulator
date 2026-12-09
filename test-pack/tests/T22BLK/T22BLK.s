; T22BLK v1 (18 Nov 2026) - final real-AES set, test 22: the 32-word block
; break, from six places
;
; What it tests (results/real-aes-puzzles.md, c; docs/HARDWARE.md,
; time.block_break and 7a, "Refresh requests and block breaks in time"):
;   T17LDRX's loop (LDRB, ADD, LDRB, SUBS, BNE; 42 ticks) from four places
;   gave 42, 45, 48 and 42 ticks a pass on the day. One rule fits all of
;   them and test 13's LDMX (puzzles, c):
;     C1 (DOC, HW 5.1.4, IC9 read literally): a sequential RAM cycle is
;        slow when the address on the bus in the cycle before it, memory
;        or internal, was a block's last word (A2-A6 all 1).
;     C0 (the emulator's present rule, INF): a sequential cycle is slow
;        when its own address is a block's first word.
;   This test repeats the four and adds two places where they differ.
;
; How: one five-word loop, 476000 passes, from six places in a 32-word
; block (X = the next block's start), three runs:
;     LDRB R2,[R10,#3]; ADD R9,R9,R2; LDRB R2,[R10,#1]; SUBS; BNE
;     INB   block + &20  as T17
;     PLAIN X - 8        as T17
;     EARLY X - 16       as T17
;     XLDR  X - 12       as T17
;     X20   X - 20       new: the loop's last word at X - 4, so its own
;                        code crosses no block, but the fetch of X follows
;                        an LDRB's internal cycle at X
;     X4    X - 4        new: the BNE's refill fetches X - 4 (an N), then X
;   R10 = buffer + &20: no data word near a block's end.
;
; Prediction, from documents and the day's results only, written before
; any run. Ticks: S 3, N 6, internal 3; refresh as T20 (worked cs = n x k
; x 1.0492 / 200000).
;   tag    k: C1  C0   worked cs: C1     C0     day (T17)
;   INB       42  42             104.9  104.9  104
;   PLAIN     45  45             112.4  112.4  112
;   EARLY     48  45             119.9  112.4  119
;   XLDR      42  45             104.9  112.4  104, 105
;   X20       42  45             104.9  112.4  (new)
;   X4        45  45             112.4  112.4  (new)
; A rule that breaks only between two S cycles would give X4 = 42.
; What it says: the first four as on the day, X20 about 105 and X4 about
; 112: C1. X20 about 112: C1 is wrong for an internal cycle at X.
; The program prints k and p for C1. p is without refresh (INB: 100,
; against the table's 104.9), as T23; compare d with the table.
;
; What it prints:
;   T22 BLK v1, CMD, START, ADDR, EXPECT (as in T17)
;   T22 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T17)
;   T22 DONE
;
; Safety notes (rules in aes-notes section 14, as T17):
;   - Writes: own stack and own variables only (no stores in the loops).
;     Nothing below &1000 is written.
;   - Reads: own buffer only (byte reads). No ROM, no Tube access.
;   - User mode only. Ordinary encodings: LDRB with an immediate offset,
;     ADD, SUBS, BNE.
;   - No SWI and no key press inside a timed loop.
;   - Does not depend on the ROM version.
;   - Expected run time: about 35 s (18 loops of 1 to 1.2 s, and printing;
;     T17's 12 loops took 22 s on the day).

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
COUNT   *       476000

; XLOOP: the loop below, $pad bytes into a 32-word block, $count passes.
; $k is the main prediction, printed as k and p. The pad is never run.
        MACRO
$lab    XLOOP  $tag,$pad,$count,$k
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
        LDRB    R2, [R10, #3]
        ADD     R9, R9, R2
        LDRB    R2, [R10, #1]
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
        =       "T22 BLK v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T22 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T22 START ",0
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
        =       "T22 ADDR  code ",0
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
        =       "T22 EXPECT about 35 s; k=ticks/iteration, p=cs predicted (C1)",0
        ALIGN
        SWI     NewLine

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_inb
        BL      run_plain
        BL      run_early
        BL      run_xldr
        BL      run_x20
        BL      run_x4
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T22 DONE",0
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

; report_head: print "T22 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T22 R",0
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
run_inb   XLOOP INB,&20,COUNT,42
run_plain XLOOP PLAIN,&78,COUNT,45
run_early XLOOP EARLY,&70,COUNT,48
run_xldr  XLOOP XLDR,&74,COUNT,42
run_x20   XLOOP X20,&6C,COUNT,42
run_x4    XLOOP X4,&7C,COUNT,45

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
pc_table &      0, 0                    ; not used here (the loop macro sets R11)
        ALIGN   128
buffer  %       128                     ; own buffer, read by the LDRBs at +&20
stack   %       &200
stack_top
code_end

        END
