; T28FRM v1 (2 Dec 2026) - Phase 14 real-AES set, test 28 (A2): the forms
; ARM BASIC's Integer REPEAT pass runs that no board loop has timed alone
;
; What it tests (tests/real-aes-unknowns.md, Predictions, G2; Chosen tests,
; A2):
;   G2's rival (e): a form not yet named is the one the emulator charges
;   too little. The forms are those in results/integer-repeat-pass.md
;   (one pass of ClockSp's Integer REPEAT line) that are on the list "Used,
;   but only inside whole programs" (tests/real-aes-unknowns.md, "Forms
;   never timed on the board"). Each loop either reads as the model or
;   names the form. BL, TEQ and the moving-base LDRB, rivals (a) to (c),
;   are test 27's.
;
; The list, and why each form is in or out (the pass's count a pass, from
; integer-repeat-pass.md's "by form" table, in brackets):
;   In:
;   FB     a failed B, BEQ (79): F1, a failed instruction other than MOV.
;   FBL    a failed BL, BLEQ (7): F1; BL is a G2 suspect, so its failed
;          form is timed apart from B's.
;   FTEQ   a failed TEQ, TEQEQ (6): F1; TEQ is a G2 suspect.
;   FLDM   a failed LDM with writeback, LDMEQIA R10!,{R5,R6} (3): F1. The
;          pass's are LDM...{..,R15}; here without R15, so that if the
;          condition ever passed it would load two words of the buffer,
;          not jump.
;   ADDSH  ADD R0,R0,R1,LSL #2 (5): F2, a fixed shift.
;   ADDPC  ADD PC,PC,R9, R9 = -4 (6, as ADD R15,R15,R4): F4, arithmetic
;          into R15. R15 as an operand reads 8 on, so each lands on the
;          next word (INF from DOC, the pipeline; the pass's own
;          ADD R15,R15,R4 jumps the same way).
;   LDRPRE LDR R0,[R10,#4] (1, LDR R12,[R13,#4]): F7, a word load,
;          pre-indexed with an immediate.
;   LDM1W  LDMIA R10!,{R0} (8 with the next): F13, one register, writeback.
;   LDM2W  LDMIA R10!,{R0,R1}: F13, two registers, writeback.
;   LDMPCW LDMIA R10!,{PC} (9): F14, an LDM that loads R15, with
;          writeback. No ^, so only the PC is loaded (DOC, SW p.24, as
;          T21's LDMPC); each copy loads the next copy's address from a
;          table in the program.
;   STM1W  STMDB R10!,{R0} (17 with the next): F15, the push of one
;          register.
;   STM2W  STMDB R10!,{R0,R1}: F15, the push of two.
;   Out:
;   BL, TEQ, LDRB R10,[R11],#1: test 27 (rivals a, b, c).
;   B taken; MOV, CMP, ADD, SUB, EOR, AND, MVN, TST, EORS, MOVS with an
;     immediate or a register: own loops on the day (T02's B and MOV).
;   A failed CMP: a failed data-processing form, as T02's FAIL (MOVEQ).
;   LDR and LDRB post-indexed with offset 0; LDRB pre-indexed immediate;
;     LDR with a fixed-shift register offset; STR post-indexed offset 0:
;     own loops on the day (T02, T03, T17, T05Q4).
;   MOV R15,R14 and MOV R15,R5 (13): F4 as ADDPC; a move needs a new
;     register value for each copy, and ADD into R15 is charged alike.
;   LDMIA R13!,{R5,R6,R15}: LDMPCW with two more words, 3 ticks each.
;   LDMIA without writeback: own loops (T02's LDM4 to 12, T21's LDM1, 2).
;
; How: three runs; each run times twelve loops. Timing by the host's TIME,
; as in T02. Each loop is T02's shape: 24 copies of one form, then SUBS
; and BNE, from a block's first word; a form with writeback has one more
; instruction, an ADD or SUB that puts R10 back, so each pass uses the
; same words. R10's start and range:
;   FLDM, LDRPRE: buffer + &20, never moved (LDRPRE reads + &24).
;   LDM1W, LDM2W: up 96 or 192 bytes from buffer + &20 (reads to + &DF).
;   STM1W, STM2W: down 96 or 192 from buffer + &100 (writes + &40 up).
;   LDMPCW: the table chain, 24 words.
; Every two-register transfer starts at a multiple of 8 bytes, so none
; meets a block's last word, and no block break falls in the data.
;
; Prediction, from documents and the day's results only, written before
; any run (INF from DOC: SW p.32's cycles, with LDM and STM 3n + 9 as the
; day's loops gave and T21 uses; a failed instruction 1S; S 3 ticks, N 6,
; internal 3; refresh 9 ticks in 192; "Sizes of difference" in
; tests/real-aes-unknowns.md):
;   k = 24 x c + 15 (SUBS 3, BNE 12), + 3 where R10 is put back.
;   cs = n x k x 1.0492 / 200000.
;   The rival for each form: one S cycle more each time it runs, k + 72.
;   tag      n      c    k: model  rival    cs: model  rival
;   FB     230000    3        87    159          105.0  191.8
;   FBL    230000    3        87    159          105.0  191.8
;   FTEQ   230000    3        87    159          105.0  191.8
;   FLDM   230000    3        87    159          105.0  191.8
;   ADDSH  230000    3        87    159          105.0  191.8
;   ADDPC   66000   12       303    375          104.9  129.8
;   LDRPRE  66000   12       303    375          104.9  129.8
;   LDM1W   65400   12       306    378          105.0  129.7
;   LDM2W   52900   15       378    450          104.9  124.9
;   LDMPCW  38300   21       522    594          104.9  119.3
;   STM1W   65400   12       306    378          105.0  129.7
;   STM2W   52900   15       378    450          104.9  124.9
; What it says, against the 1 cs clock (a reading d means d - 1 to just
; under d + 1): a loop about 105 is as the model. A loop 3 cs or more
; from 105 names its form: one tick more a copy adds 29 cs (c = 3) down
; to 4.8 cs (LDMPCW), one S cycle the rival column. Anything else:
; recorded as found.
; The program prints k and p for the model. p is without refresh (FB:
; 100, against the table's 105.0), as T20; compare d with the table.
;
; What it prints:
;   T28 FRM v1, about 40 s       (its name and expected time, first)
;   T28 CMD, START, ADDR         (as T20)
;   T28 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T20)
;   T28 DONE
;
; Safety notes (as T02 and T20):
;   - User mode throughout. No TEQP, no MOVS or LDM with ^ into R15, no
;     SWI that changes mode; SetEnv is never called, so no handler is set.
;     ADDPC and LDMPCW write R15's PC bits only (no S, no ^), each to the
;     next instruction of its own loop.
;   - Writes: own variables, own stack, and STM1W and STM2W into their own
;     buffer (buffer + &40 to + &FF), all inside the program's image.
;     Nothing below &1000 is written.
;   - Reads: own buffer and own table only. No ROM, no Tube access of its
;     own: only the Executive's SWIs WriteC, WriteS, Write0, NewLine, Word
;     (OSWORD 1, the clock), GetEnv and Exit.
;   - Every conditional copy (FB, FBL, FTEQ, FLDM) is EQ with Z clear: the
;     CMP before the loop and each SUBS that doesn't end it leave Z clear,
;     so none runs.
;   - No key presses: nothing reads the keyboard.
;   - Ends with "T28 DONE" and SWI Exit.
;   - Does not depend on the ROM version (GetEnv, OSWORD 1, write calls).
;   - Expected run time: about 40 s (36 loops of 1.0 to 1.9 s, and
;     printing); about 55 s if every form took one S cycle more.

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
        GBLA    j                       ; a count outside the macro

; TLOOP: BODY copies of INSTR, then $nfix copies (0 or 1) of FIX, then SUBS
; and BNE, from $padw words into a 32-word block. R10 starts at $r10. $k is
; the model's ticks a pass. The pad is never run.
        MACRO
$lab    TLOOP   $tag,$count,$k,$r10,$padw,$nfix
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =$r10
        MVN     R9, #3                  ; R9 = -4, for ADD PC,PC,R9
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
20                                      ; target for "BEQ %F20", "BLEQ %F20"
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
        =       "T28 FRM v1, about 40 s",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T28 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T28 START ",0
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
        =       "T28 ADDR  code ",0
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
        BL      run_fb
        BL      run_fbl
        BL      run_fteq
        BL      run_fldm
        BL      run_addsh
        BL      run_addpc
        BL      run_ldrpre
        BL      run_ldm1w
        BL      run_ldm2w
        BL      run_ldmpcw
        BL      run_stm1w
        BL      run_stm2w
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T28 DONE",0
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

; report_head: print "T28 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T28 R",0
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
INSTR   SETS    "BEQ %F20"              ; fails: Z is clear
run_fb     TLOOP FB,230000,87,buffer+&20,0,0
INSTR   SETS    "BLEQ %F20"             ; fails: Z is clear
run_fbl    TLOOP FBL,230000,87,buffer+&20,0,0
INSTR   SETS    "TEQEQ R0,#0"           ; fails: Z is clear
run_fteq   TLOOP FTEQ,230000,87,buffer+&20,0,0
INSTR   SETS    "LDMEQIA R10!,{R5,R6}"  ; fails: Z is clear
run_fldm   TLOOP FLDM,230000,87,buffer+&20,0,0
INSTR   SETS    "ADD R0,R0,R1,LSL #2"
run_addsh  TLOOP ADDSH,230000,87,buffer+&20,0,0
INSTR   SETS    "ADD PC,PC,R9"          ; R9 = -4: to the next word
run_addpc  TLOOP ADDPC,66000,303,buffer+&20,0,0
INSTR   SETS    "LDR R0,[R10,#4]"
run_ldrpre TLOOP LDRPRE,66000,303,buffer+&20,0,0
INSTR   SETS    "LDMIA R10!,{R0}"
FIX     SETS    "SUB R10,R10,#96"
run_ldm1w  TLOOP LDM1W,65400,306,buffer+&20,0,1
INSTR   SETS    "LDMIA R10!,{R0,R1}"
FIX     SETS    "SUB R10,R10,#192"
run_ldm2w  TLOOP LDM2W,52900,378,buffer+&20,0,1
INSTR   SETS    "STMDB R10!,{R0}"
FIX     SETS    "ADD R10,R10,#96"
run_stm1w  TLOOP STM1W,65400,306,buffer+&100,0,1
INSTR   SETS    "STMDB R10!,{R0,R1}"
FIX     SETS    "ADD R10,R10,#192"
run_stm2w  TLOOP STM2W,52900,378,buffer+&100,0,1

; run_ldmpcw: 24 copies of LDMIA R10!,{PC}, each loading the next copy's
; address from chain (the last, the SUB's), then SUB, SUBS and BNE, from a
; block's first word. No ^: the PC only (DOC, SW p.24).
run_ldmpcw
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =chain
        LDR     R12, =38300
        CMP     R12, #0                 ; Z clear
        B       chain_at
        ALIGN   128                     ; a 32-word block
chain_at
j       SETA    0
        WHILE   j < BODY
        LDMIA   R10!, {PC}
j       SETA    j+1
        WEND
        SUB     R10, R10, #96
        SUBS    R12, R12, #1
        BNE     chain_at
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "LDMPCW",0
        ALIGN
        MOV     R4, #BODY+3
        LDR     R5, =chain_at
        LDR     R6, =38300
        LDR     R7, =522
        LDR     R8, =(38300*522+100000)/200000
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
chain                                   ; LDMPCW's table: copy j loads chain_at + 4(j+1)
j       SETA    1
        WHILE   j <= BODY
        &       chain_at+4*j
j       SETA    j+1
        WEND
        ALIGN   128
buffer  %       &200                    ; the loops read + &20 to + &DF, write + &40 to + &FF
stack   %       &200
stack_top
code_end

        END
