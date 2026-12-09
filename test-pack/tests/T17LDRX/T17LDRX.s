; T17LDRX v1 (2 Nov 2026) - new real-AES test 17: does a fetch pay a block
; break straight after an LDR's internal cycle?
;
; What it tests (notes/timing-review.md, gap 2; time.block_break; 7a,
; "Refresh requests and block breaks in time"):
;   AB's line search (&5374, SRC) is five words, crossing a 32-word block,
;   with an LDRB's internal cycle landing on the block's first word. No
;   frozen program has a fetch crossing there: every T02, T03, T05Q4 and
;   T13 loop lies inside a block, and SNTest's loops have no LDR.
;
; How: one five-word loop of the same shape, 42 ticks a pass (SW 4.1, p.32):
;     LDRB, ADD, LDRB, SUBS, BNE = 12 + 3 + 12 + 3 + 12
;   run from four places in a 32-word block (X = the next block's start),
;   476000 passes each, about 1 s. Only the placement differs. Three runs.
;
; Prediction, from documents only, written before any run. IC9 (HW 5.1.4)
; keeps PHIEN fast on SEQ with any of A2-A6 low, "not at 32-word boundary",
; so the slow cycle is the one after a cycle at a block's last word (INF).
; SEQ is high in an internal cycle when the next address is the same (HW
; 4.3). LDR's cycles, fetch, data, internal: SW p.32, DS87 9.4, adapted; the
; internal cycle is at the next fetch's address, instruction + 12 (INF).
; A break costs an N, not an S: 3 ticks.
;   tag    loop at  mod 128  k   p    why
;   INB    B+&20    &20      42  100  no crossing
;   PLAIN  X-8      &78      45  107  plain sequential fetch crosses: 1 break
;   EARLY  X-16     &70      45  107  crosses after an S fetch. k = 48, p =
;                                     114, if the internal cycle at the last
;                                     word stretches as well (UNK)
;   XLDR   X-12     &74      42  100  AB's own placement. Fetch of X follows
;                                     an internal cycle AT X, so IC9 sees a
;                                     low A2-A6: no break. k = 45 means the
;                                     break is paid after all
; p = n x k / 200000 cs. The board adds refresh, so real times should be at
; or above p; compare the loops with each other, not with p. What it says:
;   XLDR about INB, PLAIN dearer: no break here, as IC9 reads.
;   XLDR about PLAIN, dearer than INB: the break is paid here too.
;   All four alike: no block break, against SNTest's prediction.
;
; What it prints:
;   T17 LDRX v1, CMD, START, ADDR, EXPECT (as in T01)
;   T17 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T02)
;   T17 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and own variables only (no stores in the loops).
;     Nothing below &1000 is written.
;   - Reads: own image and own buffer only. No ROM, no Tube access.
;   - User mode only. Ordinary encodings only: LDRB with an immediate
;     offset, ADD, SUBS, BNE.
;   - No SWI and no key press inside a timed loop.
;   - Expected run time: about 15 s (12 loops of about 1 s).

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

WORDS   *       5                       ; words in a loop
RUNS    *       3
COUNT   *       476000

; XLOOP: the five-word loop, $pad bytes into a 32-word block. The pad is
; never run. $k is the predicted ticks a pass, above.
        MACRO
$lab    XLOOP   $tag,$pad,$k
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =buffer
        MOV     R9, #0
        LDR     R12, =COUNT
        B       %F10
        ALIGN   128                     ; a 32-word block
        %       $pad
10      LDRB    R2, [R10, #3]
        ADD     R9, R9, R2
        LDRB    R2, [R10, #1]
        SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        ADR     R5, %B10
        LDR     R6, =COUNT
        LDR     R7, =$k
        LDR     R8, =(COUNT*$k+100000)/200000
        BL      report_tail
        LDMFD   SP!, {PC}
        LTORG
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T17 LDRX v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T17 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T17 START ",0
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
        =       "T17 ADDR  code ",0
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
        =       "T17 EXPECT about 15 s; k=ticks/iteration, p=cs predicted",0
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
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T17 DONE",0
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

; report_head: print "T17 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T17 R",0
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
; The timed loops.
run_inb   XLOOP INB,&20,42
run_plain XLOOP PLAIN,&78,45
run_early XLOOP EARLY,&70,45
run_xldr  XLOOP XLDR,&74,42

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
        ALIGN   128
buffer  %       128                     ; own buffer, read by the LDRBs
stack   %       &200
stack_top
code_end

        END
