; T02TIME v1 (24 Oct 2026) - real-AES test 2: instruction-class timing
;
; What it tests (aes-notes section 14, test 2; review F16, F17, F20):
;   How long each class of instruction takes on the real board, against
;   the cycle table in the software manual (SW 4.1, p.32) with S = 3 and
;   N = 6 ticks of the 20 MHz crystal (SW p.33).
;
; How: 12 loops, each 24 copies of one instruction, then SUBS and BNE
; (26 words). Each loop starts on a 32-word block boundary (ALIGN 128),
; so no instruction fetch inside the loop crosses into a new block. The
; loop counts are chosen so that each loop is predicted to take 100 cs
; (1 s; at 1 cs resolution that is about 1%, enough). Loops are kept
; short on purpose: this is 40-year-old hardware (USER).
; The whole set runs 3 times. Timing is by the host's TIME (OSWORD 1),
; starting on a tick edge, as in SNTest.
;
; Predicted ticks per iteration, k = 24 x c + 15, where c is the
; instruction's ticks and 15 is SUBS (1S) plus a taken BNE (2S+1N):
;   tag    instruction              c (SW 4.1)       k     count
;   MOV    MOV R0,R0                1S        = 3    87   230000
;   FAIL   MOVEQ R0,R0 (fails)      1S        = 3    87   230000
;   RSH    MOV R0,R1,LSL R2 (R2=1)  1S+1S     = 6   159   125700
;   B      B to next instruction    2S+1N     = 12  303    66000
;   LDR    LDR R0,[R10]             2S+1N     = 12  303    66000
;   STR    STR R0,[R10]             2N        = 12  303    66000
;   LDM4   LDMIA R10,{R0-R3}        (4+1)S    = 15  375    53300
;   LDM8   LDMIA R10,{R0-R7}        (8+1)S    = 27  663    30200
;   LDM12  LDMIA R10,{R0-R9,R11,LR} (12+1)S  = 39  951    21000
;   STM4   STMIA R10,{R0-R3}        3S+2N     = 21  519    38500
;   STM8   STMIA R10,{R0-R7}        7S+2N     = 33  807    24800
;   STM12  STMIA R10,{R0-R9,R11,LR} 11S+2N   = 45 1095    18300
; Predicted cs p = count x k / 200000 (1 cs = 200000 ticks) = 100 for all.
; The board adds refresh, stretched N cycles and 32-word block effects
; (aes-notes section 3), so real times should be at or above p. The
; spread between classes is the result, not the absolute values. The
; table's LDM figure, (n+1)S with no N cycle, is itself under test.
;
; What it prints:
;   T02 TIMING v1, CMD, START, ADDR, EXPECT (as in T01)
;   then one line per loop:
;   T02 R<run> <tag> a=<loop address> w=<loop words> b=<buffer>
;       n=<count> k=<predicted ticks/iteration> p=<predicted cs>
;       t0=<TIME at start> t1=<TIME at end> d=<t1-t0, cs>
;   T02 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: only this program's own stack and its own 128-byte buffer
;     (STR and STM loops). Nothing below &1000 is written.
;   - Reads: own buffer and own variables only. No ROM, no Tube access.
;   - User mode only. Ordinary encodings only: register lists have no
;     R13 or R15 (F16), the register shift amount is 1 (well away from
;     the ARM1 shift-by-32 quirk), the failed-condition loop uses EQ
;     with Z clear, not NV.
;   - No SWI and no key press inside a timed loop: results are printed
;     after each loop.
;   - Expected run time: about 40 s (36 loops of about 1 s).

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

BODY    *       24                      ; test instructions per loop
RUNS    *       3

        GBLS    INSTR                   ; the instruction a loop repeats

; TLOOP: one timed loop of BODY copies of INSTR, then SUBS and BNE.
; $tag is printed; $count is the loop count; $c is the ticks for one
; test instruction from SW 4.1.
        MACRO
$lab    TLOOP   $tag,$count,$c
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =buffer
        MOV     R2, #1                  ; shift amount for the RSH loop
        LDR     R12, =$count
        CMP     R12, #0                 ; Z clear: EQ fails in FAIL loop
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
        SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        ADR     R5, %B10
        LDR     R6, =$count
        LDR     R7, =BODY*$c+15
        LDR     R8, =($count*(BODY*$c+15)+100000)/200000
        BL      report_tail
        LDMFD   SP!, {PC}
        LTORG
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T02 TIMING v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T02 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T02 START ",0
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
        =       "T02 ADDR  code ",0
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
        =       "T02 EXPECT about 40 s; k=ticks/iteration, p=cs predicted",0
        ALIGN
        SWI     NewLine

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_mov
        BL      run_fail
        BL      run_rsh
        BL      run_b
        BL      run_ldr
        BL      run_str
        BL      run_ldm4
        BL      run_ldm8
        BL      run_ldm12
        BL      run_stm4
        BL      run_stm8
        BL      run_stm12
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T02 DONE",0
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

; report_head: print "T02 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T02 R",0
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
        MOV     R0, #BODY+2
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
INSTR   SETS    "MOV R0,R0"
run_mov   TLOOP MOV,230000,3
INSTR   SETS    "MOVEQ R0,R0"
run_fail  TLOOP FAIL,230000,3
INSTR   SETS    "MOV R0,R1,LSL R2"
run_rsh   TLOOP RSH,125700,6
INSTR   SETS    "B %F20"              ; branch to the next instruction
run_b     TLOOP B,66000,12
INSTR   SETS    "LDR R0,[R10]"
run_ldr   TLOOP LDR,66000,12
INSTR   SETS    "STR R0,[R10]"
run_str   TLOOP STR,66000,12
INSTR   SETS    "LDMIA R10,{R0-R3}"
run_ldm4  TLOOP LDM4,53300,15
INSTR   SETS    "LDMIA R10,{R0-R7}"
run_ldm8  TLOOP LDM8,30200,27
INSTR   SETS    "LDMIA R10,{R0-R9,R11,LR}"
run_ldm12 TLOOP LDM12,21000,39
INSTR   SETS    "STMIA R10,{R0-R3}"
run_stm4  TLOOP STM4,38500,21
INSTR   SETS    "STMIA R10,{R0-R7}"
run_stm8  TLOOP STM8,24800,33
INSTR   SETS    "STMIA R10,{R0-R9,R11,LR}"
run_stm12 TLOOP STM12,18300,45

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
        ALIGN   128
buffer  %       128                     ; own buffer for LDR/STR/LDM/STM
stack   %       &200
stack_top
code_end

        END
