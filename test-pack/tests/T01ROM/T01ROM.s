; T01ROM v1 (24 Oct 2026) - real-AES test 1: ROM checksum and dump
;
; What it tests (aes-notes section 14, test 1; review F15):
;   Which Executive ROM the machine has, and whether word reads from the
;   byte-wide ROM put the four bytes together in the expected order.
;
; What it does, over the 16 KB ROM at &3000000-&3003FFF:
;   1. Byte pass (LDRB only): byte sum and CRC32 (zlib CRC32).
;   2. Word pass: each word read by LDR is compared with the same four
;      bytes read by LDRB and put together low byte first. Mismatches are
;      counted, and the first one is printed.
;   3. Copies the ROM byte by byte (LDRB/STRB) into the buffer at &10000,
;      then checks the copy against the ROM again.
;   4. Saves the buffer with *SAVE ROMDUMP 10000 +4000 (last of all).
;
; What it prints (one tagged line each):
;   T01 ROMSUM v1           program name and version
;   T01 CMD   ...           command string (GetEnv R0)
;   T01 START &hh &wwww     start time (GetEnv R2: byte 4, then bytes 0-3)
;   T01 ADDR  ...           code start, code end, stack top, buffer, RAM limit
;   T01 EXPECT ...          expected run time
;   T01 SUMB  &...          byte sum
;   T01 CRC   &...          CRC32
;   T01 SUMW  &...          sum of words read by LDR
;   T01 SUMLE &...          sum of words built low byte first from LDRB
;   T01 WMIS  &...          number of words where LDR and LDRB disagree
;   T01 WFIRST &a &w &le    first such word (address, LDR value, LDRB value)
;   T01 COPYMIS &...        bytes in the copy that differ from the ROM
;   T01 TIME  &...          centiseconds for steps 1 to 3
;   T01 SAVE ...            the *SAVE command, then T01 DONE
;
; Expected values (computed on the Mac from the image files, 24 Oct 2026):
;   armeval_101 (Executive 1.00, 14 Aug 1986, our working ROM):
;     SUMB &0018465D  CRC &CAB85473  SUMLE &FE70F47B
;   armeval_100 (Executive 1.00, 6 Jun 1986):
;     SUMB &001CE97B  CRC &ED80462A  SUMLE &02ED16D4
;   brazil_005:  SUMB &00186BBC  CRC &7C27C098  SUMLE &6A502D6C
;   brazil_006:  SUMB &0018702B  CRC &9BAFCC1C  SUMLE &E9FE429B
;   WMIS &00000000 and COPYMIS &00000000 expected. If SUMW differs from
;   SUMLE, the board puts word bytes together in another order.
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: only to this program's own image (stack, strings) and to
;     the buffer &10000-&13FFF, which is checked against the RAM limit
;     from GetEnv first. Nothing below &1000 is written.
;   - Reads: ROM only (LDRB, and LDR for the word pass). No Tube access.
;   - User mode only. No exceptions expected. Ends with SWI Exit.
;   - *SAVE replaces a file called ROMDUMP on the current disc. It is the
;     last action, so if it fails (disc full, locked file) every result
;     has already been printed.
;   - Expected run time: under 5 seconds plus the save.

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
CLI     *       &05
Word    *       &07
GetEnv  *       &10
Exit    *       &11

ROMBASE *       &3000000
ROMLEN  *       &4000
BUFFER  *       &10000

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T01 ROMSUM v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T01 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T01 START ",0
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
        =       "T01 ADDR  code ",0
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
        MOV     R0, #BUFFER
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T01 EXPECT under 5 s, then *SAVE",0
        ALIGN
        SWI     NewLine

; The buffer must lie wholly below the RAM limit, or stop here.
        MOV     R0, #BUFFER
        ADD     R0, R0, #ROMLEN
        CMP     R0, R5
        BLS     buffer_ok
        SWI     WriteS
        =       "T01 ERROR buffer above RAM limit",0
        ALIGN
        SWI     NewLine
        SWI     Exit
buffer_ok

        BL      read_time
        MOV     R12, R0                 ; TIME at start

; 1. Byte pass: sum and CRC32, LDRB only.
        MOV     R4, #ROMBASE            ; pointer
        ADD     R5, R4, #ROMLEN         ; end
        MOV     R6, #0                  ; byte sum
        MVN     R7, #0                  ; CRC = &FFFFFFFF
        LDR     R8, =&EDB88320          ; CRC32 polynomial (reflected)
byte_loop
        LDRB    R9, [R4], #1
        ADD     R6, R6, R9
        EOR     R7, R7, R9
        MOV     R10, #8
crc_bit
        MOVS    R7, R7, LSR #1          ; C = bit shifted out
        EORCS   R7, R7, R8
        SUBS    R10, R10, #1
        BNE     crc_bit
        CMP     R4, R5
        BLO     byte_loop
        MVN     R7, R7                  ; final CRC
        LDR     R0, =res_sumb
        STR     R6, [R0]
        LDR     R0, =res_crc
        STR     R7, [R0]

; 2. Word pass: LDR against four LDRBs, low byte first.
        MOV     R4, #ROMBASE
        MOV     R6, #0                  ; sum of LDR words
        MOV     R7, #0                  ; sum of LDRB-built words
        MOV     R8, #0                  ; mismatch count
word_loop
        LDR     R9, [R4]
        LDRB    R10, [R4, #0]
        LDRB    R11, [R4, #1]
        ORR     R10, R10, R11, LSL #8
        LDRB    R11, [R4, #2]
        ORR     R10, R10, R11, LSL #16
        LDRB    R11, [R4, #3]
        ORR     R10, R10, R11, LSL #24
        ADD     R6, R6, R9
        ADD     R7, R7, R10
        CMP     R9, R10
        BEQ     word_same
        CMP     R8, #0                  ; first mismatch: keep it
        LDREQ   R0, =res_wfirst
        STMEQIA R0, {R4, R9, R10}
        ADD     R8, R8, #1
word_same
        ADD     R4, R4, #4
        CMP     R4, R5
        BLO     word_loop
        LDR     R0, =res_sumw
        STMIA   R0, {R6, R7, R8}        ; res_sumw, res_sumle, res_wmis

; 3. Copy to the buffer byte by byte, then check the copy.
        MOV     R4, #ROMBASE
        MOV     R6, #BUFFER
copy_loop
        LDRB    R9, [R4], #1
        STRB    R9, [R6], #1
        CMP     R4, R5
        BLO     copy_loop
        MOV     R4, #ROMBASE
        MOV     R6, #BUFFER
        MOV     R8, #0                  ; mismatch count
check_loop
        LDRB    R9, [R4], #1
        LDRB    R10, [R6], #1
        CMP     R9, R10
        ADDNE   R8, R8, #1
        CMP     R4, R5
        BLO     check_loop
        LDR     R0, =res_copymis
        STR     R8, [R0]

        BL      read_time
        SUB     R12, R0, R12            ; elapsed centiseconds

; Print the results.
        SWI     WriteS
        =       "T01 SUMB  ",0
        ALIGN
        LDR     R0, =res_sumb
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T01 CRC   ",0
        ALIGN
        LDR     R0, =res_crc
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T01 SUMW  ",0
        ALIGN
        LDR     R0, =res_sumw
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T01 SUMLE ",0
        ALIGN
        LDR     R0, =res_sumle
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T01 WMIS  ",0
        ALIGN
        LDR     R0, =res_wmis
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

        LDR     R0, =res_wmis
        LDR     R0, [R0]
        CMP     R0, #0
        BEQ     no_wfirst
        SWI     WriteS
        =       "T01 WFIRST ",0
        ALIGN
        LDR     R4, =res_wfirst
        LDR     R0, [R4, #0]
        BL      phex
        LDR     R0, [R4, #4]
        BL      phex
        LDR     R0, [R4, #8]
        BL      phex
        SWI     NewLine
no_wfirst

        SWI     WriteS
        =       "T01 COPYMIS ",0
        ALIGN
        LDR     R0, =res_copymis
        LDR     R0, [R0]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T01 TIME  ",0
        ALIGN
        MOV     R0, R12
        BL      phex
        SWI     NewLine

; 4. Save the copy. Last action, so a failure loses no results.
        SWI     WriteS
        =       "T01 SAVE  ",0
        ALIGN
        LDR     R0, =save_cmd
        SWI     Write0
        SWI     NewLine
        LDR     R0, =save_cmd
        SWI     CLI
        SWI     WriteS
        =       "T01 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; --------------------------
; read_time: R0 = low word of TIME (OSWORD 1). Uses R1.
read_time
        STMFD   SP!, {R1, LR}
        LDR     R1, =time_buf
        MOV     R0, #1
        SWI     Word
        LDR     R0, [R1]
        LDMFD   SP!, {R1, PC}

; --------------------------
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
; Data (inside the program image).
save_cmd =      "SAVE ROMDUMP 10000 +4000",0
        ALIGN
time_buf   &    0, 0
res_sumb   &    0
res_crc    &    0
res_sumw   &    0
res_sumle  &    0
res_wmis   &    0
res_wfirst &    0, 0, 0
res_copymis &   0
stack      %    &200
stack_top
code_end

        END
