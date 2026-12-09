; T35TUB v1 (3 Dec 2026) - closing real-AES set (AESTIER9), test 35: the Tube's
; upper half, and a word read of a Tube register (risky: last on the disc)
;
; What it settles (results/closing-round-analysis.md, rows S7, S8 and S9;
; docs/HARDWARE.md, tube.addr_decode, tube.width, ram.absent_bank;
; docs/ship/arm1-and-aes.md, B2, B7, B17):
;   The Tube's registers are at &1000000 (DOC, SW). AESulator has nothing
;   answer in the region's upper half, &1800000 up (tube.addr_decode
;   lower-half, INF); the rival repeats the registers there. A word read of
;   a Tube register gives the register's byte in bits 0-7, and AESulator
;   gives &FF in the other three (tube.width low-byte, and the empty value
;   of ram.absent_bank, all-ones). But the real AES showed that where
;   nothing drives the bus, at &2000000, a read sees the bus's last word,
;   the ARM's latest fetch (tests 25 and 4b). If that holds everywhere
;   nothing drives the bus, the upper bytes here, and an empty read in the
;   upper half, are the latest fetch's too: it would bear on ram.absent_bank
;   (INF), which no board here can test directly.
;
; How: handlers for data abort and address exception in place (SetEnv R6,
; R7), as T25, restored at the end. Each case after a "trying" line, with
; R2 = &DEADBEEF first. Each load is followed by MOV R0,R0 and then ORR
; R11,R11,#&A5, whose word, &E38BB0A5, is the fetch made during the load's
; data cycle (two after it, as in T25):
;     C0  LDRB R2,[&1000000]   status register 1: the control
;     U1  LDRB R2,[&1800000]   the same register's place in the upper half
;     C2  LDRB R2,[&1000000]   the control again
;     W1  LDR  R2,[&1000000]   a word read of status register 1 (last)
;   Every access is a read of status register 1 or of its place in the
;   upper half: never a data register, never a write.
;
; The rivals, and what each predicts (predictions written before any run).
; s is the status byte C0 and C2 read: bit 6 set when the parasite may
; write to register 1, bit 7 when a byte waits (DOC, AN004); its value
; depends on the host, and C0 and C2 may differ.
;   U1   A nothing answers, &FF (AESulator)                        &000000FF
;        B nothing answers, the bus keeps the latest fetch's      &000000A5
;          byte (as at &2000000)
;        C the registers repeat there (tube.addr_decode            s
;          whole-region)
;   W1   A s in bits 0-7, &FF in the rest (AESulator)              &FFFFFFss
;        B s in bits 0-7, the latest fetch in the rest              &E38BB0ss
;        C s in bits 0-7, 0 in the rest                             &000000ss
;        D nothing driven at all (tube.width undefined)             &FFFFFFFF or &E38BB0A5
;   h = 0 each time under every rival: no abort (ABORT tied to 0 V) and no
;   address exception (inside 64 MB).
;
; What it prints:
;   T35 TUB v1, CMD, START, ADDR, EXPECT (as in T25)
;   T35 F f=<the follower word, read as data>
;   T35 <tag> trying <address>
;   T35 <tag> r2=<R2> h=<n> [e=<R14>]   (0 none, 1 address exception,
;                                        2 data abort)
;   T35 RESTORED adx=.. dab=..
;   T35 DONE
;
; Safety notes (rules in aes-notes section 14, as T25 and T19):
;   - Risky: last on the disc, after a fresh boot.
;   - The discs' rule 2 (no word access to the Tube) is set aside for W1
;     alone, which reads status register 1: the chip sees the same single
;     read of the same register as an LDRB there (INF, DOC, SW: one bus
;     cycle a word). Reading a status register changes nothing in the chip
;     (DOC, AN004); the Executive reads it all the time. W1 is the last
;     access, after every other result is printed.
;   - Writes: own stack and own variables only. Nothing below &1000.
;     SetEnv changes only R6 and R7, both restored before Exit.
;   - Reads: own data, and the four reads above. No region 10.
;   - User mode, except the handlers (SVC, entered by a fault).
;   - May it stop the board? Not expected; if it stops after a "trying"
;     line, that is the result: the run sheet says what to do.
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
Word    *       &07
GetEnv  *       &10
Exit    *       &11
SetEnv  *       &12
EnterSVC *      &16

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T35 TUB v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T35 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T35 START ",0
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
        =       "T35 ADDR  code ",0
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
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T35 EXPECT under 1 s",0
        ALIGN
        SWI     NewLine

; Install the handlers: R6 (data abort) and R7 (address exception),
; so that a read that faults is recorded and the program goes on.
        BL      env_none
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_dab
        STMIA   R0, {R6, R7}            ; old_dab, old_adx

; The follower word, read as data, to show what the fetch two after each
; load is.
        SWI     WriteS
        =       "T35 F f=",0
        ALIGN
        ADR     R1, follow_C0
        LDR     R0, [R1]
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T35 C0 trying &1000000",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_C0
        BL      h_arm
        LDR     R2, =&DEADBEEF
        MOV     R1, #&1000000
        LDRB    R2, [R1]                ; the read (status register 1)
        MOV     R0, R0
follow_C0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
cont_C0
        SWI     WriteS
        =       "T35 C0 r2=",0
        ALIGN
        MOV     R0, R2
        BL      phex
        BL      p_hit
        SWI     NewLine

        SWI     WriteS
        =       "T35 U1 trying &1800000",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_U1
        BL      h_arm
        LDR     R2, =&DEADBEEF
        MOV     R1, #&1800000
        LDRB    R2, [R1]                ; the read (the upper half)
        MOV     R0, R0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
cont_U1
        SWI     WriteS
        =       "T35 U1 r2=",0
        ALIGN
        MOV     R0, R2
        BL      phex
        BL      p_hit
        SWI     NewLine

        SWI     WriteS
        =       "T35 C2 trying &1000000",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_C2
        BL      h_arm
        LDR     R2, =&DEADBEEF
        MOV     R1, #&1000000
        LDRB    R2, [R1]                ; the read (status register 1)
        MOV     R0, R0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
cont_C2
        SWI     WriteS
        =       "T35 C2 r2=",0
        ALIGN
        MOV     R0, R2
        BL      phex
        BL      p_hit
        SWI     NewLine

        SWI     WriteS
        =       "T35 W1 trying &1000000, a word",0
        ALIGN
        SWI     NewLine
        ADR     R0, cont_W1
        BL      h_arm
        LDR     R2, =&DEADBEEF
        MOV     R1, #&1000000
        LDR     R2, [R1]                ; the read (a word, status register 1)
        MOV     R0, R0
        ORR     R11, R11, #&A5          ; &E38BB0A5: the fetch during the read
cont_W1
        SWI     WriteS
        =       "T35 W1 r2=",0
        ALIGN
        MOV     R0, R2
        BL      phex
        BL      p_hit
        SWI     NewLine

; Put the old handlers back and show them.
        BL      env_none
        LDR     R0, =old_dab
        LDMIA   R0, {R6, R7}
        MOV     R0, #0
        SWI     SetEnv
        BL      env_none
        SWI     SetEnv
        MOV     R8, R7
        MOV     R9, R6
        SWI     WriteS
        =       "T35 RESTORED adx=",0
        ALIGN
        MOV     R0, R8
        BL      phex
        SWI     WriteS
        =       "dab=",0
        ALIGN
        MOV     R0, R9
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T35 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; h_arm: clear the handler record and set the continuation to R0.
h_arm
        LDR     R1, =h_r14
        MOV     R2, #0
        STR     R2, [R1, #0]
        STR     R2, [R1, #4]
        STR     R2, [R1, #8]
        STR     R0, [R1, #12]
        MOV     PC, LR

; p_hit: print "h=<n>" (0 none, 1 address exception, 2 data abort) and,
; if not 0, " e=<R14>".
p_hit
        STMFD   SP!, {R0, LR}
        SWI     WriteS
        =       "h=",0
        ALIGN
        LDR     R0, =h_hit
        LDR     R0, [R0]
        ADD     R0, R0, #"0"
        SWI     WriteC
        LDR     R0, =h_hit
        LDR     R0, [R0]
        CMP     R0, #0
        BEQ     ph_done
        SWI     WriteS
        =       " e=",0
        ALIGN
        LDR     R0, =h_r14
        LDR     R0, [R0]
        BL      phex
ph_done
        LDMFD   SP!, {R0, PC}

; env_none: R0-R7 for a SetEnv call that changes nothing (all 0, R3 = 2).
env_none
        MOV     R0, #0
        MOV     R1, #0
        MOV     R2, #0
        MOV     R3, #2
        MOV     R4, #0
        MOV     R5, #0
        MOV     R6, #0
        MOV     R7, #0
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
; The handlers (T04P2RX's). Entered from the vector at &14 (address
; exception, h_hit = 1) or &10 (data abort, h_hit = 2) in SVC mode, with
; the raw R14. R8 and R9 only; no SWI; R13 untouched.
adx_handler
        LDR     R9, =h_r14
        MOV     R8, #1
        B       h_common
dab_handler
        LDR     R9, =h_r14
        MOV     R8, #2
h_common
        STR     R8, [R9, #8]            ; h_hit
        STR     LR, [R9, #0]            ; raw R14
        MOV     R8, PC                  ; R15 here: PC with mode, flags
        STR     R8, [R9, #4]
        TEQP    PC, #0                  ; user mode, interrupts on
        MOV     R0, R0                  ; no banked register next
        LDR     PC, [R9, #12]           ; the case's continuation

        LTORG

; --------------------------
; Data.
h_r14   &       0
h_pc    &       0
h_hit   &       0
h_cont  &       0
old_dab &       0
old_adx &       0

        ALIGN
stack   %       &200
stack_top
code_end

        END
