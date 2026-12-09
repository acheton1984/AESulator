; T30UNA v1 (3 Dec 2026) - closing real-AES set (AESTIER9), test 30: a word
; load and a word store at an address that is not a multiple of 4
;
; What it settles (results/closing-round-analysis.md, row S1; docs/HARDWARE.md,
; cpu.word_unaligned; docs/ship/arm1-and-aes.md, B1):
;   The manuals say only that a word access at an unaligned address is "not
;   defined" (DOC, SW). AESulator ignores the low two bits (UNK, a stand-in).
;   The ARM2 and later ARMs rotate a loaded word so that the addressed byte
;   is in bits 0-7 (DOC, DS87 6.5.3, adapted). No known AES program does
;   it: a filler, allowed for this closing round (owner, 3 Dec 2026).
;
; How: a buffer of two words, &44332211 at B and &88776655 at B+4, B a
; multiple of 16. Each case loads R0, with R0 = &DEADBEEF first:
;     L0  LDR  R0,[B]      the control: an aligned word
;     L1  LDR  R0,[B+1]
;     L2  LDR  R0,[B+2]
;     L3  LDR  R0,[B+3]
;     LB  LDRB R0,[B+1]    the control: a byte load at the same address
; Then the stores, each into a fresh pair of zero words at C and C+4:
;     S2  STR  R1,[C+2]    R1 = &AABBCCDD; then the words at C and C+4
;     S1  STR  R1,[C+1]
; Reads and writes of its own buffers only.
;
; The rivals, and what each predicts (predictions written before any run):
;                     L0        L1        L2        L3        LB
;   A ignore low bits &44332211 &44332211 &44332211 &44332211 &00000022
;     (AESulator's default, cpu.word_unaligned ignore-low-bits)
;   B rotate, as ARM2 &44332211 &11443322 &22114433 &33221144 &00000022
;     (cpu.word_unaligned rotate)
;   C the four bytes  &44332211 &55443322 &66554433 &77665544 &00000022
;     from the address up (no ARM is known to do it: INF)
;   Anything else: a result in itself.
;   Stores:           S2: C, C+4              S1: C, C+4
;   A and B           &AABBCCDD, &00000000    &AABBCCDD, &00000000
;     (a store ignores the low bits on the ARM2, DOC, DS87 6.5.3, adapted)
;   C                 &CCDD0000, &0000AABB    &BBCCDD00, &000000AA
;   A rotated store   &CCDDAABB, &00000000    &BBCCDDAA, &00000000 (INF)
;   L0 and LB other than shown: the program is wrong, not the board.
;
; What it prints:
;   T30 UNA v1, CMD, START, ADDR, EXPECT (as in T25)
;   T30 <case> r0=<R0>               for L0 to L3 and LB
;   T30 <case> c=<word at C> c4=<word at C+4>   for S2 and S1
;   T30 DONE
;
; Safety notes (rules in aes-notes section 14, as T25):
;   - Writes: own stack and own buffers only. Nothing below &1000.
;   - Reads: own data only. No Tube access, no region 10, no SetEnv.
;   - User mode throughout. No exception is expected: the ARM1 has no
;     alignment check (DOC, SW: only the address exception, bits 26-31),
;     and every address here is inside the program.
;   - May it stop the board? Not expected: if it does after a case's line,
;     that is the result, and the run sheet says what to do.
;   - Does not depend on the ROM version.
;   - Expected run time: under 1 s.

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
GetEnv  *       &10
Exit    *       &11

; LCASE: print "T30 <tag> r0=" and R0 after LDR R0 from B + $off, with
; R0 = &DEADBEEF first.
        MACRO
        LCASE   $tag,$off
        LDR     R1, =bufB
        LDR     R0, =&DEADBEEF
        LDR     R0, [R1, #$off]         ; the load
        MOV     R4, R0
        SWI     WriteS
        =       "T30 $tag r0=",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     NewLine
        MEND

; SCASE: clear C and C+4, store R1 = &AABBCCDD at C + $off, print both words.
        MACRO
        SCASE   $tag,$off
        LDR     R2, =bufC
        MOV     R0, #0
        STR     R0, [R2]
        STR     R0, [R2, #4]
        LDR     R1, =&AABBCCDD
        STR     R1, [R2, #$off]         ; the store
        SWI     WriteS
        =       "T30 $tag c=",0
        ALIGN
        LDR     R2, =bufC
        LDR     R0, [R2]
        BL      phex
        SWI     WriteS
        =       "c4=",0
        ALIGN
        LDR     R2, =bufC
        LDR     R0, [R2, #4]
        BL      phex
        SWI     NewLine
        MEND

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T30 UNA v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T30 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T30 START ",0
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
        =       "T30 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "B ",0
        ALIGN
        LDR     R0, =bufB
        BL      phex
        SWI     WriteS
        =       "C ",0
        ALIGN
        LDR     R0, =bufC
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T30 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; The buffer B: &44332211, &88776655 (written here, so the image holds
; nothing that a rival could mistake).
        LDR     R1, =bufB
        LDR     R0, =&44332211
        STR     R0, [R1]
        LDR     R0, =&88776655
        STR     R0, [R1, #4]

        LCASE   L0,0
        LCASE   L1,1
        LCASE   L2,2
        LCASE   L3,3
; LB: the byte control, written out.
        LDR     R1, =bufB
        LDR     R0, =&DEADBEEF
        LDRB    R0, [R1, #1]            ; the load
        MOV     R4, R0
        SWI     WriteS
        =       "T30 LB r0=",0
        ALIGN
        MOV     R0, R4
        BL      phex
        SWI     NewLine
        SCASE   S2,2
        SCASE   S1,1

        SWI     WriteS
        =       "T30 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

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
; Data.
        ALIGN   16
bufB    %       16
bufC    %       16
stack   %       &200
stack_top
code_end

        END
