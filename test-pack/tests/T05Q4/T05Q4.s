; T05Q4 v1 (24 Oct 2026) - real-AES test 5, part 3: ARM1 quirk Q4
;
; Test 5 is three programs, one per quirk (T05Q1, T05Q2, T05Q4), so that
; a crash in one cannot cost the others (rule 10; the overseer's request,
; 24 Oct 2026). Run order on the day: Q1, Q4, then Q2. Same tests and
; output lines as T05QRK v3.
;
; What it tests (aes-notes section 4 quirks table and section 14, test 5;
; review F18):
;   Q4  LDR with the offset shifted by a register. The instruction is
;       given as a word, &E79A0112 = LDR R0,[R10,R2,LSL R1] (SW 2.3:
;       0111 = [Rn,Rm], same shift field as data processing). R10 points
;       at a table whose word i is &5A5A0000+i; R2 = 4, R1 = 1.
;         R0 = &5A5A0002: offset 4 LSL 1 = 8, the register shift (ARM1)
;         R0 = &5A5A0004: offset 4 LSL 2 = 16, bits 11-7 read as a fixed
;                         shift amount
;         anything else: recorded as found
;       ARM2 and later make this encoding undefined: an emulator of
;       those may trap here (the Executive prints "Undefined
;       instruction at ..." and returns to the prompt; SRC).
;       Then two timed loops (1 s each, as in T02): a control loop of
;       LDR R0,[R10,R2,LSL #1] (2S+1N, k=303) and the Q4 instruction
;       (2S+1N+1S ShiftTime, k=375). Predicted 100 cs each.
;
; What it prints:
;   T05Q4 LDRSHIFT v1
;   T05 CMD, START, ADDR, EXPECT (as in T01)
;   T05 Q4 about to run &E79A0112
;   T05 Q4 r=<R0>
;   T05 R1 <tag> ... (timed loops, format as in T02)
;   T05 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and own variables only and own 256-byte table. Nothing below
;     &1000 is written.
;   - Reads: own data only. No ROM, no Tube access. User mode only.
;   - The only uncertain encoding is the Q4 word (rule 4). Every
;     register its fields can name is set first: R10 (Rn) = own table,
;     R0 (Rd) = sentinel, R1 (Rs) = 1, R2 (Rm) = 4. Any reading of the
;     shift field (register shift, or a fixed shift of up to 31 taken
;     from bits 11-7, here 2) gives an address inside the table. No
;     writeback (bit 21 = 0). If it traps (B-Em does), the Executive
;     prints "Undefined instruction at ...", a register dump, and
;     returns to the prompt (SRC; seen in B-Em), so nothing is lost.
;   - Expected run time: about 2 s (two timed loops of about 1 s).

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

BODY    *       24
Q4WORD  *       &E79A0112               ; LDR R0,[R10,R2,LSL R1]
SENTINEL *      &DEADBEEF

        GBLS    INSTR

; TLOOP: as in T02TIME. BODY copies of INSTR, then SUBS and BNE, aligned
; to a 32-word block. Sets R10 = table, R1 = 1, R2 = 4 for the Q4 loops.
        MACRO
$lab    TLOOP   $tag,$count,$c
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R10, =table
        MOV     R1, #1
        MOV     R2, #4
        LDR     R12, =$count
        B       %F10
        ALIGN   128
10
        LCLA    i
i       SETA    0
        WHILE   i < BODY
        $INSTR
i       SETA    i+1
        WEND
        SUBS    R12, R12, #1
        BNE     %B10
        BL      stop_timer
        SWI     WriteS
        =       "T05 R1 $tag",0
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
        =       "T05Q4 LDRSHIFT v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T05 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T05 START ",0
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
        =       "T05 ADDR  code ",0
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
        =       "table ",0
        ALIGN
        LDR     R0, =table
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T05 EXPECT about 2 s; may trap on an ARM2 emulator",0
        ALIGN
        SWI     NewLine

; Fill the table: word i = &5A5A0000 + i, for i = 0 to 63.
        LDR     R0, =table
        LDR     R1, =&5A5A0000
        MOV     R2, #64
fill
        STR     R1, [R0], #4
        ADD     R1, R1, #1
        SUBS    R2, R2, #1
        BNE     fill

; --------------------------
; Q4: LDR with register-shifted offset, once, then timed.
        SWI     WriteS
        =       "T05 Q4 about to run &E79A0112",0
        ALIGN
        SWI     NewLine
        LDR     R10, =table             ; Rn
        LDR     R0, =SENTINEL           ; Rd
        MOV     R1, #1                  ; Rs
        MOV     R2, #4                  ; Rm
        DCD     Q4WORD                  ; LDR R0,[R10,R2,LSL R1]
        MOV     R4, R0
        SWI     WriteS
        =       "T05 Q4 r=",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     NewLine

        BL      run_ctl
        BL      run_q4

        SWI     WriteS
        =       "T05 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; --------------------------
; start_timer, stop_timer and report_tail: as in T02TIME.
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

stop_timer
        STMFD   SP!, {R0, R1, LR}
        LDR     R1, =time_buf
        MOV     R0, #1
        SWI     Word
        LDR     R0, [R1]
        LDR     R1, =t1
        STR     R0, [R1]
        LDMFD   SP!, {R0, R1, PC}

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
        LDR     R0, =table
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
; Timed loops: control (fixed shift) and Q4 (register shift).
INSTR   SETS    "LDR R0,[R10,R2,LSL #1]"
run_ctl   TLOOP CTL,66000,12
INSTR   SETS    "DCD Q4WORD"
run_q4    TLOOP Q4,53300,15

; --------------------------
; Data (inside the program image).
        ALIGN
t0      &       0
t1      &       0
time_buf &      0, 0
        ALIGN   128
table   %       256                     ; word i = &5A5A0000 + i
stack   %       &200
stack_top
code_end

        END
