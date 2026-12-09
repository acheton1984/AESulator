; T37REP v1 (3 Dec 2026) - the 2 MB disc (AESTIER10), test 37: where RAM
; repeats on a 2 MB board. Run with the memory card removed. Read only,
; apart from the program's own two words.
;
; What it settles (docs/HARDWARE.md, ram.repeat; settled on 4 MB, 15 Nov
; 2026: +4, +8, +12 MB repeat, +1 and +2 MB do not): which places in
; region 00, below 16 MB, repeat bank 0 or bank 1 when only 2 MB is
; fitted. AESulator decodes the bank from A20 and A21 and ignores A22 and
; A23 (INF from DOC, HW 5.1.2's RAS equations; UTIL 2.3), so with no card
; a place 4, 8 or 12 MB up repeats, and 2, 3, 6 or 7 MB up reads nothing.
;
; How: own0 is a word of the program, own1 = own0 + 1 MB, also the
; program's. For k = 2 to 15, q = own0 + k MB is read twice, with own0 =
; X0 and own1 = X1, then with both inverted (as T04's part 1). The program
; names the result: "bank 0" if a1 = X0 and a2 = NOT X0, "bank 1" for X1,
; else "none". Each read is followed by MOV R0,R0 and ORR R11,R11,#&A5
; (&E38BB0A5), as in T36.  X0 = &A55A3C02, X1 = &A55A3C13.
;
; The rivals, and what each predicts (written before any run), k MB up
; (0 "bank 0", 1 "bank 1", - "none"):
;   k                     2  3  4  5  6  7  8  9 10 11 12 13 14 15
;   A AESulator           -  -  0  1  -  -  0  1  -  -  0  1  -  -
;     (A20, A21 select the bank; A22, A23 ignored)
;   B a 2 MB repeat       0  1  0  1  0  1  0  1  0  1  0  1  0  1
;     (A21 not decoded with the card out, or a repeat of the fitted size)
;   C nothing above 2 MB  -  -  -  -  -  -  -  -  -  -  -  -  -  -
;     answers (A22, A23 decoded)
;   Under A and C, "none" reads as T36's R2 and R3 do (AESulator: the bus's
;   last word, &E38BB0A5). With the card fitted (4 MB), A's pattern holds,
;   and 2, 3, 6, 7 ... MB up are the card's RAM ("none"), as on 15 Nov.
;
; What it prints:
;   T37 REP v1, CMD, START, ADDR (with own0), as T35
;   T37 RAM 2 MB ... or 4 MB ... (from the Executive's RAM limit)
;   T37 EXPECT, then T37 F f=<the follower word, read as data>
;   T37 +<k> q=<address> a1=<..> a2=<..> <bank 0, bank 1 or none>
;   T37 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack, own0 and own1 only, put back to 0 at the end.
;     Never a probe address. Nothing below &1000.
;   - own1 must be below the Executive's RAM limit, or the program stops
;     before writing anything (SKIPPED).
;   - Reads: own data, and the probe addresses in region 00, below 16 MB.
;     Never the Tube, region 10 or ROM. Nothing can abort or fault.
;   - User mode throughout; no handlers changed.
;   - Does not depend on the ROM version.
;   - Expected run time: under 1 s.

R0     RN      0
R1     RN      1
R2     RN      2
R3     RN      3
R4     RN      4
R5     RN      5
R6     RN      6
R7     RN      7
R8     RN      8
R9     RN      9
R10    RN      10
R11    RN      11
R12    RN      12
SP      RN      13
LR      RN      14
PC      RN      15

WriteC  *       &00
WriteS  *       &01
Write0  *       &02
NewLine *       &03
GetEnv  *       &10
Exit    *       &11

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T37 REP v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T37 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T37 START ",0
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
        =       "T37 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "own ",0
        ALIGN
        LDR     R0, =own0
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

; The RAM the Executive found: 2 MB with the card out, 4 MB with it in.
        SWI     WriteS
        =       "T37 RAM ",0
        ALIGN
        CMP     R5, #&200000
        BHI     ram_four
        SWI     WriteS
        =       "2 MB: the card is out, as this disc needs",0
        ALIGN
        B       ram_said
ram_four
        SWI     WriteS
        =       "4 MB: the card is fitted, so this is not the 2 MB run",0
        ALIGN
ram_said
        SWI     NewLine

; Safety: own1, the program's word 1 MB above own0, must be inside the RAM
; the Executive gives the program. On any AES it is (lim is near 2 MB or
; 4 MB); if not, stop here having written nothing.
        LDR     R0, =own0
        ADD     R0, R0, #&100000
        ADD     R0, R0, #&100
        CMP     R0, R5
        BLO     room_ok
        SWI     WriteS
        =       "T37 SKIPPED: no room for own1",0
        ALIGN
        SWI     NewLine
        B       finish
room_ok

        SWI     WriteS
        =       "T37 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; The follower word, read as data: the fetch made during each probe's read.
        SWI     WriteS
        =       "T37 F f=",0
        ALIGN
        LDR     R1, =follower
        LDR     R0, [R1]
        BL      phex
        SWI     NewLine

        MOV     R9, #2                  ; k, in MB
rep_loop
        LDR     R0, =&A55A3C02
        LDR     R1, =&A55A3C13
        BL      set_marks
        LDR     R3, =own0
        ADD     R3, R3, R9, LSL #20     ; q = own0 + k MB
        LDR     R4, =&DEADBEEF
        LDR     R4, [R3]                ; a1, the read
        MOV     R0, R0
follower
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
        LDR     R0, =&5AA5C3FD
        LDR     R1, =&5AA5C3EC
        BL      set_marks
        LDR     R6, =&DEADBEEF
        LDR     R6, [R3]                ; a2, the read
        MOV     R0, R0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
        SWI     WriteS
        =       "T37 +",0
        ALIGN
        CMP     R9, #10
        SWIHS   &100+"1"
        SUBHS   R0, R9, #10
        MOVLO   R0, R9
        ADD     R0, R0, #"0"
        SWI     WriteC
        SWI     WriteS
        =       " q=",0
        ALIGN
        MOV     R0, R3
        BL      phex
        SWI     WriteS
        =       "a1=",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     WriteS
        =       "a2=",0
        ALIGN
        MOV     R0, R6
        BL      phex
        LDR     R0, =&A55A3C02
        LDR     R1, =&5AA5C3FD
        CMP     R4, R0
        CMPEQ   R6, R1
        BEQ     said_b0
        LDR     R0, =&A55A3C13
        LDR     R1, =&5AA5C3EC
        CMP     R4, R0
        CMPEQ   R6, R1
        BEQ     said_b1
        SWI     WriteS
        =       "none",0
        ALIGN
        B       said
said_b0
        SWI     WriteS
        =       "bank 0",0
        ALIGN
        B       said
said_b1
        SWI     WriteS
        =       "bank 1",0
        ALIGN
said
        SWI     NewLine
        ADD     R9, R9, #1
        CMP     R9, #16
        BLO     rep_loop

; Put own0 and own1 back to 0.
        MOV     R0, #0
        MOV     R1, #0
        BL      set_marks

finish
        SWI     WriteS
        =       "T37 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; --------------------------
; set_marks: own0 = R0, own1 = R1 (the program's own two words).
set_marks
        LDR     R2, =own0
        STR     R0, [R2]
        ADD     R2, R2, #&100000
        STR     R1, [R2]
        MOV     PC, LR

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
; Data. own0 is a word of the program's own; own1 is own0 + 1 MB, also the
; program's (below lim, checked at the start). Every write in the program
; goes to own0, own1 or the stack (and, in T36 only, one word each at
; own0 + 2 MB and own0 + 3 MB, which on a 2 MB board can only be lost or
; land on own0 or own1).
        ALIGN
own0    &       0
        &       0
        &       0
        &       0
stack   %       &200
stack_top
code_end

        END

