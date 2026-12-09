; T13PLC v2 (25 Oct 2026; called T13PLACE in the first draft) - real-AES test 13: loop placement
;
; What it tests (aes-notes section 14, test 13; items 11, 13; review
; F17, F26):
;   Whether where code and data sit in RAM changes the timing:
;   (a) the bank: the RAM banks are selected by A20 and A21 (HW p.28),
;       so the same loop is run from its place in the program and from
;       copies at the same low address bits in each 1 MB window
;       (+&100000, +&200000, +&300000). Same 32-word alignment, only
;       the bank differs.
;   (b) LDM across a 32-word block: sequential page-mode cycles continue
;       only inside a 32-word block (item 13, IC9 equations), so an
;       LDMIA of four words that crosses a block boundary may cost more
;       than one inside a block.
;
; How: as T02TIME. Each loop is 24 copies of one instruction, then SUBS,
; BNE and MOV PC,LR (27 words), starting on a 32-word block, called by
; address and timed with the host's TIME.
;   tag     where                    instruction        count   k    p
;   MOVIMG  in the program           MOV R0,R0          230000  87   100
;   MOVB1   program +&100000         MOV R0,R0          230000  87   100
;   MOVB2   program +&200000         MOV R0,R0          230000  87   100
;   MOVB3   program +&300000         MOV R0,R0          230000  87   100
;   LDMIN   in the program, R10 at a block start
;                                    LDMIA R10,{R0-R3}  53300   375  100
;   LDMX    as LDMIN, R10 at 8 bytes before a block end (the four words
;           cross into the next block)
;                                    LDMIA R10,{R0-R3}  53300   375  100
; k is from SW 4.1 (MOV 1S; LDM of 4 = 5S; SUBS 1S; BNE 2S+1N). Expected
; (INF): the four MOV loops alike unless the banks differ; LDMX slower
; than LDMIN if the block rule applies to data cycles (by about 3 ticks
; per LDM if one S becomes an N: k = 447, about 119 cs).
; A copy is made only if it ends below GetEnv's memory limit (the boot
; code sizes RAM, so the limit is below any repeat of low memory); it
; is read back and checked before it is run. The whole set runs 3
; times. SNTest at 2x and 4x is left out (USER: no longer runs than
; needed).
;
; What it prints:
;   T13 PLACE v2, CMD, START, ADDR, EXPECT (as in T01)
;   T13 COPY  to=<address> ok   (or "skipped: above limit", or
;             "BAD readback": then that loop is not run)
;   T13 R<run> <tag> a= w= b= n= k= p= t0= t1= d=   (as T02; a = where
;       the loop ran, b = R10 for the LDM loops)
;   T13 R<run> <tag> skipped: no good copy in that bank   (v2: a bank
;       whose copy was above the limit or failed its read-back, e.g.
;       RAM not fitted, is never run, and each run says so)
;   T13 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack and variables, and three 2 x 27-word copies of
;     the loops at program +&100000, +&200000, +&300000, only below
;     GetEnv's memory limit (user RAM the Executive gives to programs,
;     UTIL 2.3). Their low address bits are those of the program
;     (&1xxx), so they can never land on &0000-&0FFF even if RAM
;     repeated every 1 MB. Nothing below &1000 is written.
;   - Reads: own image and the copies. No ROM, no Tube access.
;   - User mode only. Ordinary encodings only. No SWI and no key press
;     inside a timed loop.
;   - Expected run time: about 30 s (18 loops of about 1 s, plus
;     printing).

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
NCOPY   *       BODY+3                  ; words in a loop

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T13 PLACE v2",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T13 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T13 START ",0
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
        =       "T13 ADDR  code ",0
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
        LDR     R0, =ldmbuf
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T13 EXPECT about 30 s; k=ticks/iteration, p=cs predicted",0
        ALIGN
        SWI     NewLine

        BL      make_copies

        MOV     R0, #1
main_run
        LDR     R1, =run_no
        STR     R0, [R1]
        LDR     R4, =tmpl_mov
        MOV     R2, #0
        ADR     R3, tag_movimg
        BL      run_mov
        LDR     R4, =tmpl_mov+&100000
        MOV     R2, #1
        ADR     R3, tag_movb1
        BL      run_mov
        LDR     R4, =tmpl_mov+&200000
        MOV     R2, #2
        ADR     R3, tag_movb2
        BL      run_mov
        LDR     R4, =tmpl_mov+&300000
        MOV     R2, #3
        ADR     R3, tag_movb3
        BL      run_mov
        LDR     R9, =ldmbuf
        ADR     R3, tag_ldmin
        BL      run_ldm
        LDR     R9, =ldmbuf+&78
        ADR     R3, tag_ldmx
        BL      run_ldm
        LDR     R1, =run_no
        LDR     R0, [R1]
        ADD     R0, R0, #1
        CMP     R0, #RUNS+1
        BNE     main_run

        SWI     WriteS
        =       "T13 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

tag_movimg =    "MOVIMG",0
tag_movb1  =    "MOVB1",0
tag_movb2  =    "MOVB2",0
tag_movb3  =    "MOVB3",0
tag_ldmin  =    "LDMIN",0
tag_ldmx   =    "LDMX",0
        ALIGN

        LTORG

; --------------------------
; make_copies: copy tmpl_mov (NCOPY words) to tmpl_mov + 1, 2, 3 MB if
; the copy ends below the memory limit; read it back. copy_ok[n] = 1 if
; the copy for window n is good.
make_copies
        STMFD   SP!, {LR}
        SWI     GetEnv
        MOV     R6, R1                  ; memory limit
        MOV     R7, #1                  ; window 1 to 3
mc_win
        LDR     R0, =copy_ok
        MOV     R1, #0
        STR     R1, [R0, R7, LSL #2]
        LDR     R4, =tmpl_mov
        ADD     R5, R4, R7, LSL #20     ; destination
        SWI     WriteS
        =       "T13 COPY  to=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        ADD     R0, R5, #NCOPY*4
        CMP     R0, R6
        BLS     mc_do
        SWI     WriteS
        =       "skipped: above limit",0
        ALIGN
        B       mc_next
mc_do
        MOV     R2, #NCOPY
mc_copy
        LDR     R0, [R4], #4
        STR     R0, [R5], #4
        SUBS    R2, R2, #1
        BNE     mc_copy
        LDR     R4, =tmpl_mov           ; read back
        ADD     R5, R4, R7, LSL #20
        MOV     R2, #NCOPY
mc_chk
        LDR     R0, [R4], #4
        LDR     R1, [R5], #4
        CMP     R0, R1
        BNE     mc_bad
        SUBS    R2, R2, #1
        BNE     mc_chk
        LDR     R0, =copy_ok
        MOV     R1, #1
        STR     R1, [R0, R7, LSL #2]
        SWI     WriteS
        =       "ok",0
        ALIGN
        B       mc_next
mc_bad
        SWI     WriteS
        =       "BAD readback: not run",0
        ALIGN
mc_next
        SWI     NewLine
        ADD     R7, R7, #1
        CMP     R7, #4
        BNE     mc_win
        LDMFD   SP!, {PC}

; run_mov: time the MOV loop at R4 (window R2: 0 = in the program,
; 1-3 = copies; skipped if that copy is not good); R3 = tag string.
run_mov
        STMFD   SP!, {LR}
        CMP     R2, #0
        BEQ     rm_go
        LDR     R0, =copy_ok
        LDR     R0, [R0, R2, LSL #2]
        CMP     R0, #0
        BNE     rm_go
        BL      report_head             ; v2: say so (overseer)
        MOV     R0, R3
        SWI     Write0
        SWI     WriteS
        =       " skipped: no good copy in that bank",0
        ALIGN
        SWI     NewLine
        LDMFD   SP!, {PC}
rm_go
        MOV     R11, R3
        MOV     R9, #0
        BL      start_timer
        LDR     R12, =230000
        MOV     LR, PC                  ; return to the BL below
        MOV     PC, R4
        BL      stop_timer
        BL      report_head
        MOV     R0, R11
        SWI     Write0
        MOV     R5, R4
        LDR     R6, =230000
        MOV     R7, #87
        MOV     R8, #100
        BL      report_tail
        LDMFD   SP!, {PC}

; run_ldm: time the LDM loop with R10 = R9; R3 = tag string.
run_ldm
        STMFD   SP!, {LR}
        MOV     R11, R3
        MOV     R10, R9
        BL      start_timer
        LDR     R12, =53300
        LDR     R4, =tmpl_ldm
        MOV     LR, PC
        MOV     PC, R4
        BL      stop_timer
        BL      report_head
        MOV     R0, R11
        SWI     Write0
        LDR     R5, =tmpl_ldm
        LDR     R6, =53300
        LDR     R7, =375
        MOV     R8, #100
        BL      report_tail
        LDMFD   SP!, {PC}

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

; report_head: print "T13 R<run> ".
report_head
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "T13 R",0
        ALIGN
        LDR     R0, =run_no
        LDR     R0, [R0]
        ADD     R0, R0, #"0"
        SWI     WriteC
        SWI     &100+" "
        LDMFD   SP!, {R0, PC}

; report_tail: print the rest of a loop's line.
; In: R5 loop address, R6 count, R7 ticks/iteration, R8 predicted cs,
; R9 data address (b=).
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
        MOV     R0, #BODY+3
        BL      phex
        SWI     WriteS
        =       "b=",0
        ALIGN
        MOV     R0, R9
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

        LTORG

; --------------------------
; The loops (position-independent: only relative branches). Each is
; BODY copies of one instruction, SUBS, BNE and MOV PC,LR.
        ALIGN   128
tmpl_mov
        GBLA    i
i       SETA    0
        WHILE   i < BODY
        MOV     R0, R0
i       SETA    i+1
        WEND
        SUBS    R12, R12, #1
        BNE     tmpl_mov
        MOV     PC, LR

        ALIGN   128
tmpl_ldm
i       SETA    0
        WHILE   i < BODY
        LDMIA   R10, {R0-R3}
i       SETA    i+1
        WEND
        SUBS    R12, R12, #1
        BNE     tmpl_ldm
        MOV     PC, LR

; --------------------------
; Data (inside the program image).
        ALIGN
run_no  &       0
t0      &       0
t1      &       0
time_buf &      0, 0
copy_ok &       0, 0, 0, 0
        ALIGN   128
ldmbuf  %       256                     ; two 32-word blocks
stack   %       &200
stack_top
code_end

        END
