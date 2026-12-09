; T03MEM v2 (25 Oct 2026) - real-AES test 3: ROM against RAM loads
;
; What it tests (aes-notes section 14, test 3; items 14, 49; review F27):
;   What a load from the byte-wide ROM costs against one from RAM. The
;   ROM is one byte wide, so a word load needs four byte accesses with
;   wait states (HW p.34); the number of ticks is not known (item 14).
;
; How: as T02TIME. Four loops, each 24 copies of one instruction, then
; SUBS and BNE (26 words, starting on a 32-word block), timed with the
; host's TIME. R10 = own buffer (RAM), R11 = &3000000 (the start of the
; ROM, read only).
;   tag      instruction        count   p (cs, if it cost the same as RAM)
;   RAMLDR   LDR R0,[R10]       66000   100   (2S+1N = 12 ticks, as T02)
;   RAMLDRB  LDRB R0,[R10]      66000   100
;   ROMLDR   LDR R0,[R11]       16500    25
;   ROMLDRB  LDRB R0,[R11]      16500    25
;   TUBELDRB LDRB R0,[R9]       16500    25   (v2; R9 = &1000000, R1STAT)
; The ROM loops run a quarter as many times, so a ROM load costing four
; times a RAM load takes about 1 s; d/p is the cost relative to RAM.
; The whole set runs 3 times.
; v2 (USER, 25 Oct 2026): a loop of byte reads from the Tube's R1STAT
; register at exactly &1000000. Harmless (SRC): the Executive reads R1STAT
; with LDRB before every character it prints (Kernel SWRTC); a status
; register read takes nothing out of a FIFO (only the data registers
; do). The Tube's wait states, and any synchronisation with the host's
; 2 MHz clock, decide its cost (items 14, 49).
;
; What it prints:
;   T03 MEMTIME v2, CMD, START, ADDR, EXPECT (as in T01)
;   T03 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T02)
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and own variables only (no stores in the loops).
;     Nothing below &1000 is written.
;   - Reads: own buffer, the ROM word at &3000000, and R1STAT at exactly
;     &1000000 by LDRB only (v2; rule 2: no word load, no store, never a
;     data register). User mode only. Ordinary encodings only.
;   - No SWI and no key press inside a timed loop.
;   - Expected run time: about 10 s if ROM loads cost four RAM loads;
;     up to about 30 s if they cost ten (INF).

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
ROMBASE *       &3000000
R1STAT  *       &1000000                ; Tube register 1 status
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
        LDR     R11, =ROMBASE
        LDR     R9, =R1STAT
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
        =       "T03 MEMTIME v2",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T03 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T03 START ",0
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
        =       "T03 ADDR  code ",0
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
        =       "T03 EXPECT about 10-30 s; k=ticks/iteration (RAM), p=cs if RAM-speed",0
        ALIGN
        SWI     NewLine

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_ramldr
        BL      run_ramldrb
        BL      run_romldr
        BL      run_romldrb
        BL      run_tubeldrb
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T03 DONE",0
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

; report_head: print "T03 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T03 R",0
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
INSTR   SETS    "LDR R0,[R10]"
run_ramldr  TLOOP RAMLDR,66000,12
INSTR   SETS    "LDRB R0,[R10]"
run_ramldrb TLOOP RAMLDRB,66000,12
INSTR   SETS    "LDR R0,[R11]"
run_romldr  TLOOP ROMLDR,16500,12
INSTR   SETS    "LDRB R0,[R11]"
run_romldrb TLOOP ROMLDRB,16500,12
INSTR   SETS    "LDRB R0,[R9]"
run_tubeldrb TLOOP TUBELDRB,16500,12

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
