; T04P1MP v1 (25 Oct 2026) - real-AES test 4, part 1: memory map, read only
;
; What it tests (aes-notes section 14, test 4; items 1b, 6, 8, 51;
; review F02, F05, F06, F07):
;   (a) Whether RAM repeats above the fitted 4 MB (the RAS decode uses
;       A20, A21; whether A22, A23 are decoded is not known, item 1b).
;   (b) Whether the 16 KB ROM repeats through region 11 (&3000000 up;
;       INF: it should, every &4000, if the ROM decode ignores the
;       upper address lines).
;   Read only at every probe address (F02): the program writes only to
;   its own 4-byte signature word and reads elsewhere.
;
; How, RAM: for each offset (1, 2, 4, 8, 12 MB), with sig = the
; program's own signature word and p = sig + offset:
;   write X to sig, read an unrelated word of the program, read p (a1);
;   write NOT X to sig, read the unrelated word, read p (a2).
; p is an alias of sig only if a1 = X and a2 = NOT X (F06: a floating
; bus can return the last value read, which the unrelated read
; displaces). X = &A55A00nn, nn = the offset in MB.
; How, ROM: for each base, sum the 4096 words there and count the words
; that differ from the same word at &3000000.
; Handlers for data abort and address exception (SetEnv R6, R7) are in
; place throughout, as in T07ADX v2, and restored at the end: a probe
; that faults prints h=1 or h=2 and the program goes on.
;
; Expected (INF): RAM: +1 and +2 MB are other fitted RAM (alias 0);
; +4, +8, +12 MB alias 1 if A22, A23 are not decoded. ROM: every block
; mis=0 with the same sum, if the ROM repeats. On the AES no probe can
; abort (ABORT tied to 0 V); BeebEm aborts unmapped reads (T07).
;
; What it prints:
;   T04P1MP MEMMAP v1
;   T04 CMD, START, ADDR, EXPECT (as in T01)
;   T04 RAM off=<offset> p=<address> a1=<..> a2=<..> alias=<0/1> h=<n>
;   T04 ROM base=<address> sum=<..> mis=<words differing> h=<n>
;   T04 RESTORED adx=.. dab=..
;   T04 DONE
;
; Safety notes (rules in aes-notes section 14):
;   - Writes: own stack, own variables and own signature word only.
;     Never a probe address. Nothing below &1000 is written. SetEnv
;     changes only R6 and R7 (R0-R2, R4, R5 = 0, R3 = 2: no change, UTIL
;     2.4.19), both restored before Exit.
;   - Reads: the probe addresses below &1000000 (RAM region, up to sig +
;     12 MB) and in region 11 (ROM, &3000000-&3FFFFFF). Never region 01
;     (Tube) or region 10 (part 2 reads that, alone).
;   - User mode, except the handlers (SVC, entered by a fault), as in
;     T07ADX.
;   - Expected run time: under 2 s.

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
SetEnv  *       &12

ROMBASE *       &3000000
ROMSIZE *       &4000

SENT    *       &DEADBEEF

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T04P1MP MEMMAP v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0
        MOV     R5, R1
        MOV     R6, R2

        SWI     WriteS
        =       "T04 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T04 START ",0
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
        =       "T04 ADDR  code ",0
        ALIGN
        LDR     R0, =start
        BL      phex
        SWI     WriteS
        =       "end ",0
        ALIGN
        LDR     R0, =code_end
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T04 EXPECT under 2 s",0
        ALIGN
        SWI     NewLine

; Install the handlers: R6 (data abort) and R7 (address exception),
; so that a probe that faults is recorded and the program goes on.
        BL      env_none
        LDR     R6, =dab_handler
        LDR     R7, =adx_handler
        SWI     SetEnv
        LDR     R0, =old_dab
        STMIA   R0, {R6, R7}            ; old_dab, old_adx

; --------------------------
; RAM probes.
        LDR     R10, =ram_offs
ram_loop
        LDR     R7, [R10], #4
        CMP     R7, #0
        BEQ     ram_done
        BL      ram_probe
        B       ram_loop
ram_done

; ROM probes.
        LDR     R10, =rom_bases
rom_loop
        LDR     R7, [R10], #4
        CMP     R7, #0
        BEQ     rom_done
        BL      rom_probe
        B       rom_loop
rom_done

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
        =       "T04 RESTORED adx=",0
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
        =       "T04 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

        LTORG

; --------------------------
; ram_probe: R7 = offset. Prints one RAM line. Keeps R10.
ram_probe
        STMFD   SP!, {LR}
        ADR     R0, rp_cont
        BL      h_arm
        LDR     R4, =sig
        ADD     R5, R4, R7              ; probe address
        LDR     R1, =SENT               ; a1, a2 until read
        MOV     R2, R1
        LDR     R0, =&A55A0000
        ORR     R0, R0, R7, LSR #20     ; X
        STR     R0, [R4]                ; X into own word
        LDR     R6, =decoy
        LDR     R6, [R6]                ; unrelated read
        LDR     R1, [R5]                ; a1 (read only)
        MVN     R3, R0
        STR     R3, [R4]                ; NOT X into own word
        LDR     R6, =decoy
        LDR     R6, [R6]
        LDR     R2, [R5]                ; a2 (read only)
rp_cont
        MOV     R6, #0                  ; alias flag
        CMP     R1, R0
        BNE     rp_print
        MVN     R3, R0
        CMP     R2, R3
        MOVEQ   R6, #1
rp_print
        LDR     R3, =ram_res
        STMIA   R3, {R1, R2, R6}
        SWI     WriteS
        =       "T04 RAM off=",0
        ALIGN
        MOV     R0, R7
        BL      phex
        SWI     WriteS
        =       "p=",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     WriteS
        =       "a1=",0
        ALIGN
        LDR     R3, =ram_res
        LDR     R0, [R3, #0]
        BL      phex
        SWI     WriteS
        =       "a2=",0
        ALIGN
        LDR     R3, =ram_res
        LDR     R0, [R3, #4]
        BL      phex
        SWI     WriteS
        =       "alias=",0
        ALIGN
        LDR     R3, =ram_res
        LDR     R0, [R3, #8]
        ADD     R0, R0, #"0"
        SWI     WriteC
        SWI     &100+" "
        BL      p_hit
        SWI     NewLine
        LDMFD   SP!, {PC}

; rom_probe: R7 = base. Sum the 4096 words there and count those that
; differ from the same word at ROMBASE. Prints one ROM line. Keeps R10.
rom_probe
        STMFD   SP!, {LR}
        ADR     R0, rb_cont
        BL      h_arm
        MOV     R1, #0                  ; sum
        MOV     R2, #0                  ; mismatches
        MOV     R3, #0                  ; offset
        LDR     R4, =ROMBASE
rb_word
        LDR     R5, [R7, R3]            ; read only
        LDR     R6, [R4, R3]
        ADD     R1, R1, R5
        CMP     R5, R6
        ADDNE   R2, R2, #1
        ADD     R3, R3, #4
        CMP     R3, #ROMSIZE
        BNE     rb_word
rb_cont
        LDR     R3, =rom_res
        STMIA   R3, {R1, R2}
        SWI     WriteS
        =       "T04 ROM base=",0
        ALIGN
        MOV     R0, R7
        BL      phex
        SWI     WriteS
        =       "sum=",0
        ALIGN
        LDR     R3, =rom_res
        LDR     R0, [R3, #0]
        BL      phex
        SWI     WriteS
        =       "mis=",0
        ALIGN
        LDR     R3, =rom_res
        LDR     R0, [R3, #4]
        BL      phex
        BL      p_hit
        SWI     NewLine
        LDMFD   SP!, {PC}

; h_arm: clear the handler record and set the continuation to R0.
h_arm
        LDR     R1, =h_r14
        MOV     R2, #0
        STR     R2, [R1, #0]
        STR     R2, [R1, #4]
        STR     R2, [R1, #8]
        STR     R0, [R1, #12]
        MOV     PC, LR

; p_hit: print " h=<n>" (0 none, 1 address exception, 2 data abort) and,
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

; env_none: R0-R7 for a SetEnv call that changes nothing (all 0,
; R3 = 2).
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

; phex: print R0 as "&xxxxxxxx ".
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

; --------------------------
; The handlers. Entered from the vector at &14 (address exception,
; h_hit = 1) or &10 (data abort, h_hit = 2) in SVC mode (INF), with the
; raw R14. Use R8 and R9 only; no SWI; R13 untouched.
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
        MOV     R0, R0                  ; no banked register next (rule 6)
        LDR     PC, [R9, #12]           ; the case's continuation

        LTORG

; --------------------------
; Data.
ram_offs  &     &100000, &200000, &400000, &800000, &C00000, 0
rom_bases &     &3000000, &3004000, &3008000, &3010000, &3100000
          &     &3800000, &3FFC000, 0
ram_res &       0, 0, 0
rom_res &       0, 0
decoy   &       &3C3C3C3C               ; the unrelated word
sig     &       0                       ; the only word the probes write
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
