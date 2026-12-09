; T21LDM v1 (18 Nov 2026) - final real-AES set, test 21: what an LDM costs,
; and where its extra cycle sits
;
; What it tests (results/real-aes-puzzles.md, a; docs/HARDWARE.md,
; time.ldm_cycles):
;   On the day LDM4, 8 and 12 cost 21, 33 and 45 ticks each: 3n + 9, the
;   1985 manual's (n+1)S + 1N (SW85 p.21), not the 1986 manual's (n+1)S
;   (SW p.32, 3n + 3). Open: small counts, the cycles' shape, and an LDM
;   that loads R15. Shapes with the same total (puzzles, a):
;     A2 (DOC, DS87 9.7, adapted): first word N, the rest S, then one
;        internal cycle at the next fetch's address, the next fetch fast.
;     A3 (UNK): no internal cycle; the fetch after the last word is an N.
;   They cost the same inside a block, and differ where the next fetch
;   follows a cycle at a block's last word (puzzles, c's rule).
;
; How: three parts, three runs. Timing by the host's TIME, as in T02.
;   Data: R10 = buffer + &20, so no data word is near a block's end.
;   Part 1 (a.1): T02's form, 24 copies, then SUBS and BNE:
;     LDM1  LDMIA R10,{R0}       66000 passes
;     LDM2  LDMIA R10,{R0,R1}    53300 passes
;   Part 2 (a.2): a five-word loop, 416000 passes:
;     LDMIA R10,{R0,R1}; MOV R0,R0; LDMIA R10,{R0,R1}; SUBS; BNE
;     IN    from block + &20
;     X16   from X - 16: the SUBS at X - 4, the second LDM's fetch of
;           X - 4 is followed (A2) by its internal cycle at X - 4
;   Part 3 (a.3): two-word loops, from block + &20:
;     BCTL  SUBS R12,R12,#1; BNE (back)                      1330000 passes
;     LDMPC SUBS R12,R12,#1; LDMNEIA R11,{R0,PC}            740000 passes
;           R11 = pc_table: a word for R0, then the loop's address. No ^,
;           so only the PC is loaded (DOC, SW p.24); flags are SUBS's.
;
; Prediction, from documents and the day's results only, written before
; any run. Ticks: S 3, N 6, internal 3; block rule and refresh as T20.
; Worked cs = n x k x 1.0492 / 200000.
;   tag    k: SW85/A2  A3   SW p.32   worked cs: SW85/A2  A3     SW p.32
;   LDM1       303     303  159                  104.9    104.9  55.0
;   LDM2       375     375  231                  104.9    104.9  64.6
;   IN          48      48   36                  104.7    104.7  78.6
;   X16         54      51   39                  117.8    111.3  85.1
;   BCTL        15      15   15                  104.7    104.7  104.7
;   LDMPC       27      27   21                  104.8    104.8  81.5
;   LDMPC: SUBS 3, then an LDM of two words with R15: 3n + 9 = 15, plus
;   "+1 S + 1 N if R15 written" (SW85 p.21; SW p.32 the same) = 24. On SW
;   p.32's base, (n+1)S + 1S + 1N = 18.
; What it says:
;   LDM1, LDM2 about 105: 3n + 9 holds for one and two registers.
;   X16 about 118: A2 (an internal cycle at the end). About 111: A3.
;   LDMPC about 105: R15 costs 1S + 1N on top of 3n + 9.
; The program prints k and p for SW85 with A2. p is without refresh (LDM1:
; 100, against the table's 104.9), as T23; compare d with the table.
;
; What it prints:
;   T21 LDM v1, CMD, START, ADDR, EXPECT (as in T17)
;   T21 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T17)
;   T21 DONE
;
; Safety notes (rules in aes-notes section 14, as T02):
;   - Writes: own stack and own variables only (no stores in the loops).
;     Nothing below &1000 is written.
;   - Reads: own buffer and own table only. No ROM, no Tube access.
;   - User mode only. Ordinary encodings: LDMIA without ^ and without
;     writeback; no R13 in any list. The LDM that loads R15 loads the
;     loop's own address from the program's own table.
;   - No SWI and no key press inside a timed loop.
;   - Does not depend on the ROM version.
;   - Expected run time: about 25 s (18 loops of 1 to 1.2 s, and printing).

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

; LLOOP: the loop below, $pad bytes into a 32-word block, $count passes.
; $k is the main prediction, printed as k and p. The pad is never run.
        MACRO
$lab    LLOOP  $tag,$pad,$count,$k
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
        LDMIA   R10, {R0, R1}
        MOV     R0, R0
        LDMIA   R10, {R0, R1}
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

; BLOOP: the loop below, $pad bytes into a 32-word block, $count passes.
; $k is the main prediction, printed as k and p. The pad is never run.
        MACRO
$lab    BLOOP  $tag,$pad,$count,$k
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
        SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        MOV     R4, #2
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
        =       "T21 LDM v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T21 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T21 START ",0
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
        =       "T21 ADDR  code ",0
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
        =       "T21 EXPECT about 25 s; k=ticks/iteration, p=cs predicted (SW85, A2)",0
        ALIGN
        SWI     NewLine

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_ldm1
        BL      run_ldm2
        BL      run_in
        BL      run_x16
        BL      run_bctl
        BL      run_ldmpc
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T21 DONE",0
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

; report_head: print "T21 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T21 R",0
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
INSTR   SETS    "LDMIA R10,{R0}"
run_ldm1  TLOOP LDM1,66000,303
INSTR   SETS    "LDMIA R10,{R0,R1}"
run_ldm2  TLOOP LDM2,53300,375
run_in    LLOOP IN,&20,416000,48
run_x16   LLOOP X16,&70,416000,54
run_bctl  BLOOP BCTL,&20,1330000,15

; run_ldmpc: put the loop's address into pc_table + 4, then run the loop
; (SUBS; LDMNEIA R11,{R0,PC}), which ends when the LDM's condition fails.
run_ldmpc
        STMFD   SP!, {LR}
        LDR     R0, =pc_loop_10
        LDR     R1, =pc_table
        STR     R0, [R1, #4]
        BL      start_timer
        LDR     R11, =pc_table
        LDR     R12, =740000
        CMP     R12, #0                 ; Z clear
        B       pc_loop_10
        ALIGN   128                     ; a 32-word block
        %       &20
pc_loop_10
        SUBS    R12, R12, #1
        LDMNEIA R11, {R0, PC}
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "LDMPC",0
        ALIGN
        MOV     R4, #2
        ADR     R5, pc_loop_10
        LDR     R6, =740000
        LDR     R7, =27
        LDR     R8, =(740000*27+100000)/200000
        BL      report_tail
        LDMFD   SP!, {PC}
        LTORG

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
        ALIGN   128
buffer  %       &40                     ; own buffer: the LDMs read at +&20
pc_table &      0, 0                    ; at buffer + &40: R0's word, then the loop's address
        %       &38
stack   %       &200
stack_top
code_end

        END
