; T06TUBE v1 (25 Oct 2026) - real-AES test 6: cost of host calls over the Tube
;
; What it tests (aes-notes section 14, test 6; items 14, 25; review F19):
;   How long a call that goes to the BBC host over the Tube takes, from
;   the ARM side: OSWORD 1 (read TIME; also how BASIC's TIME and
;   ClockSp's calibration read the clock) and OSBYTE &87 (read the
;   character at the text cursor and the screen mode; no side effects).
;   Both always go to the host (SRC, Kernel SWORD, SBYTE: OSBYTE above
;   &7F is sent in full; &8E and &9D are special and are not used).
;   Controls: the same loop with no call (EMPTY), and with GetEnv, a SWI
;   the Executive answers itself without the Tube (LOCAL).
;
; How: each loop is 4 copies of [MOV R1,R11 ; <set-up> ; <call>], then
; SUBS R9 and BNE, n times, timed with the host's TIME as in T02.
; R11 = own 8-byte block for OSWORD 1. The Executive's SWI code saves
; and restores R10-R12 and keeps R0 and R1 (SRC, Kernel SLVK, SWORD).
;   tag    call                      n
;   EMPTY  (MOV R0,R0)            1000
;   LOCAL  SWI GetEnv            10000
;   WORD   SWI Word, R0=1         1000
;   BYTE   SWI Byte, R0=&87       1000
; Per call: d x 10000 / (4 x n) microseconds. EMPTY is the loop's own
; cost for 1000 (about 0 cs); subtract it from WORD and BYTE. No
; prediction (UNK): the host's side of the Tube decides it.
; The whole set runs 3 times.
;
; What it prints:
;   T06 TUBE v1, CMD, START, ADDR, EXPECT (as in T01)
;   T06 R<run> <tag> a= w= b= n= k=0 p=0 t0= t1= d=   (as T02; k and p
;   are not predicted here)
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack, own variables and own 8-byte block (OSWORD 1
;     writes 5 bytes there). Nothing below &1000 is written.
;   - Reads: own data only. No direct Tube access (the calls are the
;     Executive's SWIs). User mode only. OSBYTE &87 only reads.
;   - No key press during the loops (Escape is passed to the ARM).
;   - Expected run time: about 10 s (UNK: depends on the host).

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
Byte    *       &06

BODY    *       4                       ; calls per loop
RUNS    *       3

        GBLS    SETUP                   ; the instruction before each call
        GBLS    CALL                    ; the call

; SLOOP: one timed loop of BODY copies of [MOV R1,R11; SETUP; CALL],
; then SUBS and BNE on R9. $tag is printed; $count is the loop count.
        MACRO
$lab    SLOOP   $tag,$count
$lab    ROUT
        STMFD   SP!, {LR}
        BL      start_timer
        LDR     R11, =word_blk
        LDR     R9, =$count
        B       %F10
        ALIGN   128                     ; loop starts a 32-word block
10
        LCLA    i
i       SETA    0
        WHILE   i < BODY
        MOV     R1, R11
        $SETUP
        $CALL
i       SETA    i+1
        WEND
        SUBS    R9, R9, #1
        BNE     %B10
        BL      stop_timer
        BL      report_head
        SWI     WriteS
        =       "$tag",0
        ALIGN
        ADR     R5, %B10
        LDR     R6, =$count
        MOV     R7, #0                  ; k: no prediction
        MOV     R8, #0                  ; p: no prediction
        BL      report_tail
        LDMFD   SP!, {PC}
        LTORG
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T06 TUBE v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T06 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T06 START ",0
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
        =       "T06 ADDR  code ",0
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
        =       "T06 EXPECT about 10 s; per call = d*10000/(4*n) us",0
        ALIGN
        SWI     NewLine

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        BL      run_empty
        BL      run_local
        BL      run_word
        BL      run_byte
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T06 DONE",0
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

; report_head: print "T06 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T06 R",0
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
        MOV     R0, #BODY*3+2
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
SETUP   SETS    "MOV R0,R0"
CALL    SETS    "MOV R0,R0"
run_empty SLOOP EMPTY,1000
SETUP   SETS    "MOV R0,R0"
CALL    SETS    "SWI GetEnv"
run_local SLOOP LOCAL,10000
SETUP   SETS    "MOV R0,#1"
CALL    SETS    "SWI Word"
run_word  SLOOP WORD,1000
SETUP   SETS    "MOV R0,#&87"
CALL    SETS    "SWI Byte"
run_byte  SLOOP BYTE,1000

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
word_blk &      0, 0                    ; OSWORD 1 block (5 bytes used)
        ALIGN   128
buffer  %       128                     ; own buffer for LDR/STR/LDM/STM
stack   %       &200
stack_top
code_end

        END
