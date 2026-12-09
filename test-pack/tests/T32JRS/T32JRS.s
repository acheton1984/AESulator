; T32JRS v1 (3 Dec 2026) - closing real-AES set (AESTIER9), test 32: ten-second
; loops ending in a jump, with and without a register shift
;
; What it settles (results/closing-round-analysis.md, row T1; docs/HARDWARE.md,
; time.refresh_internal; docs/ship/arm1-and-aes.md, B13):
;   A refresh that falls due during the internal cycle after the data of a
;   load into R15 starts under it, and nets 6 ticks before the jump's fetch,
;   not 9 (the real AES, 2 Dec 2026: test 23's TRAP 1032, against 1049).
;   After a data-processing register shift, whose internal cycle is
;   followed by an ordinary non-sequential fetch, it does not (the register-
;   shift loops of both days, 152). Untested: an internal cycle followed by
;   a jump's fetch that is not a load's, which tells "after a load's data"
;   (AESulator 2.2.0) from "before any jump" (INF, a rival). A register-
;   shifted data-processing jump is that case.
;
; How: two loops, two runs, each about 10.5 s, timed by TIME as T23. Each
; is 24 x MOV R0,R0, SUBS, then a jump back to the loop's start (R9), from
; a block's first word, R0 = R1 = 0:
;     JRS  ADDNE PC,R9,R0,LSL R1   a register-shifted jump   2220000 passes
;     JMP  ADDNE PC,R9,R0          the control, no shift     2300000 passes
;   The loop's 28 words (with the two fetched ahead) sit inside one block,
;   so in a pass a refresh can start only at the jump's fetch, or, under
;   the rival, under JRS's internal cycle.
;
; Prediction, written before any run. Ticks a pass, without refresh (SW
; p.32, with the board's register-shift cycle): JMP 27S + 1N = 87; JRS 27S
; + 1I + 1N = 90. Worked cs = n x k x f / 200000, f the refresh factor, f =
; 192 / (192 - c), c the mean ticks a refresh costs.
;   loop  k   rival                                   c     f        cs
;   JMP   87  any (no internal cycle)                 9     1.04918  1049.7
;   JRS   90  A after a load's data only (2.2.0)      9     1.04918  1048.1
;   JRS   90  B before any jump's fetch               6.2   1.03337  1032.3
;   Under B a refresh due anywhere in the pass but the jump's own fetch
;   (84 of 90 ticks) starts under the internal cycle and nets 6; one due
;   during the fetch costs 9 (c = (84 x 6 + 6 x 9) / 90).
;   Each tick a pass more in k adds about 11.6 cs to JRS: k = 91 under A,
;   1059.8. The board's long loops read about 0.7 cs under the model (test
;   23: MOV 1049 against 1049.7), so A reads about 1047 or 1048 and B about
;   1031 or 1032. JMP tells whether this disc's timing matches test 23's.
; The program prints k and p (without refresh) as T23.
;
; What it prints:
;   T32 JRS v1, CMD, START, ADDR, EXPECT (as in T23)
;   T32 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T23)
;   T32 DONE
;
; Safety notes (rules in aes-notes section 14, as T02 and T23):
;   - Writes: own stack and own variables only. Nothing below &1000. No
;     SetEnv, no handler: nothing in it can raise an exception.
;   - Reads: own data only. No Tube access, no region 10.
;   - User mode throughout. The jumps are to the loop's own start.
;   - No key press while it runs. No SWI inside a timed loop.
;   - May it stop the board? Not expected: it is T23's MOV loop with
;     another jump.
;   - Does not depend on the ROM version.
;   - Expected run time: about 45 s (4 loops of about 10.5 s). The screen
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

RUNS    *       2
BODY    *       24

        GBLS    JUMP                    ; the jump a JLOOP ends with

; JLOOP: one timed loop of BODY x MOV R0,R0, then SUBS and JUMP back to its
; start (R9), from a block's first word (as T02TIME and T23). R0 = R1 = 0,
; so the jump's shift, where there is one, adds nothing to the address.
; $k is the main prediction a pass.
        MACRO
$lab    JLOOP   $tag,$count,$k
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        ADR     R9, %F10
        MOV     R0, #0
        MOV     R1, #0
        LDR     R12, =$count
        B       %F10
        ALIGN   128                     ; loop starts a 32-word block
10
        LCLA    i
i       SETA    0
        WHILE   i < BODY
        MOV     R0, R0
i       SETA    i+1
        WEND
        SUBS    R12, R12, #1
        $JUMP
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

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T32 JRS v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T32 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T32 START ",0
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
        =       "T32 ADDR  code ",0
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
        =       "T32 EXPECT about 45 s; k=ticks/iteration, p=cs predicted",0
        ALIGN
        SWI     NewLine

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_jrs
        BL      run_jmp
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T32 DONE",0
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

; report_head: print "T32 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T32 R",0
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
JUMP    SETS    "ADDNE PC,R9,R0,LSL R1" ; a register-shifted jump back
run_jrs   JLOOP JRS,2220000,90
JUMP    SETS    "ADDNE PC,R9,R0"        ; the same jump, no shift: the control
run_jmp   JLOOP JMP,2300000,87

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
        ALIGN   128
buffer  %       128                     ; not used by the loops; report_tail prints its address
stack   %       &200
stack_top
code_end

        END
