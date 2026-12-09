; T36ABS v1 (3 Dec 2026) - the 2 MB disc (AESTIER10), test 36: what a
; missing RAM bank reads, and whether a write there is lost. Run with the
; memory card (the daughter board with banks 2 and 3) removed. The most
; important test on the disc: first.
;
; What it settles (docs/HARDWARE.md, ram.absent_bank and ram.absent_write;
; tests/real-aes-unknowns.md, B7): with 2 MB fitted, banks 2 and 3
; (&200000-&3FFFFF) have no RAM (INF from DOC, HW: RAS2 and RAS3 go only
; to the card's connector). Nothing answers a read there. AESulator gives
; the bus's last word, the ARM's latest fetch, as the real AES does at
; &2000000 and in the Tube's undriven lanes (tests 25 and 35): INF.
;
; How: own0 is a word of the program; own1 = own0 + 1 MB, also the
; program's. Each probe address is own0 + 2 MB (bank 2) or own0 + 3 MB
; (bank 3): the place each would repeat if a bank repeated there. Each
; read is followed by MOV R0,R0 and ORR R11,R11,#&A5, whose word,
; &E38BB0A5, is the fetch made during the read's data cycle (as T25 and
; T35). Word reads are done twice, with own0 = X0 and own1 = X1 and then
; with both inverted, so a repeat (a1 = X, a2 = NOT X) is told from a bus
; that keeps a value.  X0 = &A55A3C02, X1 = &A55A3C13.
;     R2  LDR  at own0 + 2 MB                 a1, a2
;     R3  LDR  at own0 + 3 MB                 a1, a2
;     B2  LDRB at own0 + 2 MB + 1             b (own0 = X0)
;     W2  STR &3CC3A522 at own0 + 2 MB, then read own0 (o0), own1 (o1)
;         and own0 + 2 MB (r)
;     W3  STR &3CC3A533 at own0 + 3 MB, then the same three reads
;
; The rivals, and what each predicts (written before any run):
;   R2   A nothing answers: the bus's last word (AESulator)   a1=a2=&E38BB0A5
;        B nothing answers: all ones                           a1=a2=&FFFFFFFF
;        C bank 0 repeats there (A21 not decoded,              a1=&A55A3C02 a2=&5AA5C3FD
;          or a repeat of the fitted 2 MB)
;        D anything else: 0, or bits that change (floating)
;   R3   A, B, D as R2
;        C bank 1 repeats there                                 a1=&A55A3C13 a2=&5AA5C3EC
;        E bank 0 repeats there (A20 and A21 not decoded)       a1=&A55A3C02 a2=&5AA5C3FD
;   B2   A byte 1 of the bus's last word (AESulator)           b=&000000B0
;        B all ones                                             b=&000000FF
;        C byte 1 of own0 (bank 0 repeats)                      b=&0000003C
;   W2   A lost (AESulator):  o0=X0          o1=X1          r=&E38BB0A5
;        B lost, all ones:    o0=X0          o1=X1          r=&FFFFFFFF
;        C bank 0 repeats:    o0=&3CC3A522   o1=X1          r=&3CC3A522
;        D kept there:        o0=X0          o1=X1          r=&3CC3A522
;   W3   A, B, D as W2, with &3CC3A533
;        C bank 1 repeats:    o0=X0          o1=&3CC3A533   r=&3CC3A533
;        E bank 0 repeats:    o0=&3CC3A533   o1=X1          r=&3CC3A533
;   With the card fitted (4 MB), banks 2 and 3 are RAM: R2, R3 and B2 read
;   whatever is there, and W2 and W3 give D's lines.
;
; What it prints:
;   T36 ABS v1, CMD, START, ADDR (with own0), as T35
;   T36 RAM 2 MB ... or 4 MB ... (from the Executive's RAM limit)
;   T36 EXPECT, then T36 F f=<the follower word, read as data>
;   T36 R2 q=<address> a1=<..> a2=<..>, and the same for R3
;   T36 B2 q=<address> b=<..>
;   T36 W2 q=<address> o0=<..> o1=<..> r=<..>, and the same for W3
;   T36 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack, own0, own1, and one word each at own0 + 2 MB and
;     own0 + 3 MB (W2, W3). On a 2 MB board those can only be lost, or
;     land on own0 or own1, since the bank decode uses A20 and A21 (INF
;     from DOC, HW 5.1.2); with the card fitted they are free RAM below
;     lim. own0 and own1 are put back to 0 at the end. Nothing below &1000.
;   - own1 must be below the Executive's RAM limit, or the program stops
;     before writing anything (SKIPPED).
;   - Reads: own data, and the probe addresses in region 00. Never the
;     Tube, region 10 or ROM. Nothing can abort or fault: every address is
;     below 64 MB and the AES ties ABORT low.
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
        =       "T36 ABS v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T36 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T36 START ",0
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
        =       "T36 ADDR  code ",0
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
        =       "T36 RAM ",0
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
        =       "T36 SKIPPED: no room for own1",0
        ALIGN
        SWI     NewLine
        B       finish
room_ok

        SWI     WriteS
        =       "T36 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; The follower word, read as data: the fetch made during each probe's read.
        SWI     WriteS
        =       "T36 F f=",0
        ALIGN
        LDR     R1, =follower
        LDR     R0, [R1]
        BL      phex
        SWI     NewLine

; R2 and R3: word reads of the missing banks.
        LDR     R9, =&200000
        LDR     R10, =lab_R2
        BL      probe_read
        LDR     R9, =&300000
        LDR     R10, =lab_R3
        BL      probe_read

; B2: a byte read of bank 2.
        LDR     R0, =&A55A3C02
        LDR     R1, =&A55A3C13
        BL      set_marks
        LDR     R3, =own0
        ADD     R3, R3, #&200000
        ADD     R3, R3, #1
        LDR     R7, =&DEADBEEF
        LDRB    R7, [R3]                ; the read
        MOV     R0, R0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
        SWI     WriteS
        =       "T36 B2 q=",0
        ALIGN
        MOV     R0, R3
        BL      phex
        SWI     WriteS
        =       "b=",0
        ALIGN
        MOV     R0, R7
        BL      phex
        SWI     NewLine

; W2 and W3: one write to each missing bank, then the reads.
        LDR     R9, =&200000
        LDR     R8, =&3CC3A522
        LDR     R10, =lab_W2
        BL      probe_write
        LDR     R9, =&300000
        LDR     R8, =&3CC3A533
        LDR     R10, =lab_W3
        BL      probe_write

; Put own0 and own1 back to 0.
        MOV     R0, #0
        MOV     R1, #0
        BL      set_marks

finish
        SWI     WriteS
        =       "T36 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

lab_R2  =       "T36 R2 q=",0
lab_R3  =       "T36 R3 q=",0
lab_W2  =       "T36 W2 q=",0
lab_W3  =       "T36 W3 q=",0
        ALIGN

; probe_read: R9 = offset from own0, R10 = label. Prints one line.
probe_read
        STMFD   SP!, {LR}
        LDR     R0, =&A55A3C02
        LDR     R1, =&A55A3C13
        BL      set_marks
        LDR     R3, =own0
        ADD     R3, R3, R9              ; the probe address
        LDR     R4, =&DEADBEEF
        LDR     R4, [R3]                ; a1, the read
        MOV     R0, R0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
        LDR     R0, =&5AA5C3FD
        LDR     R1, =&5AA5C3EC
        BL      set_marks
        LDR     R6, =&DEADBEEF
        LDR     R6, [R3]                ; a2, the read
        MOV     R0, R0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
        MOV     R0, R10
        SWI     Write0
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
        SWI     NewLine
        LDMFD   SP!, {PC}

; probe_write: R9 = offset from own0, R8 = the value, R10 = label.
probe_write
        STMFD   SP!, {LR}
        LDR     R0, =&A55A3C02
        LDR     R1, =&A55A3C13
        BL      set_marks
        LDR     R3, =own0
        ADD     R3, R3, R9              ; the probe address
        STR     R8, [R3]                ; the write
        LDR     R2, =own0
        LDR     R4, [R2]                ; o0
        ADD     R2, R2, #&100000
        LDR     R5, [R2]                ; o1
        LDR     R6, =&DEADBEEF
        LDR     R6, [R3]                ; r, the read
        MOV     R0, R0
follower
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
        MOV     R0, R10
        SWI     Write0
        MOV     R0, R3
        BL      phex
        SWI     WriteS
        =       "o0=",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     WriteS
        =       "o1=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     WriteS
        =       "r=",0
        ALIGN
        MOV     R0, R6
        BL      phex
        SWI     NewLine
        LDMFD   SP!, {PC}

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

