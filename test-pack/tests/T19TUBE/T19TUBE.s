; T19TUBE v1 (2 Nov 2026) - new real-AES test 19: the Tube from the ARM's side
;
; What it tests (notes/stage-reports/stage-5b-step0.md; Stage 5b; USER, 2 Nov
; 2026): no frozen program touches a Tube data register (rule 2). This one
; goes straight to the registers, under the owner's rule 2a. It is in the
; spirit of the published R3 test and not a copy: the access patterns are the
; same, so that the logs compare line by line; the program, its host routine
; and its output are ours. The Tube's own test needs a 6502 parasite.
;
; How: user mode throughout. The ARM reads and writes the registers with LDRB
; and STRB (SRC, Kernel:101-108). The host's side goes through SWI Byte:
; OSBYTE 150 reads a Tube address, OSBYTE 151 writes the control register, and
; OSBYTE &88 reaches a host routine through USERV. The routine stores with an
; absolute STY, because OSBYTE 151's indexed store reads the address first
; (INF), which would take a byte. It is put at &900 with OSWORD 6. Results go
; to a buffer and print at the end, so nothing but these calls crosses the
; Tube while the test runs. The host's idle loop reads only R1 and R2 (SRC,
; Host230 &0036-&0050), and it empties R1 before it answers a command, so
; nothing waits in R1 when a reset comes.
;
; Prediction, from documents only, written before any run. Labels as in
; notes/aes-notes.md. ULA = transcriptions/tube_r3_tests/ULA, a real Ferranti
; chip's log, second-hand (USER); for the AES it is INF, through item 29.
;
; A. Flags. FLAG lines: w written, p seen by the parasite, h by the host.
;   p = h in every line, the low six bits (DOC, AN p.14). V, Q, I, J each
;   change alone, and the last FLAG line shows them set again (DOC, AN p.13). M = 0 and P = 0 at the start (SRC, Host230
;   &0450, INF that it still holds), or T19 SKIPPED prints and nothing runs.
;
; B. Register 3, four sections, each line in the ULA's own form.
;   Flags, every line: as ULA (USER). Valid bytes: as ULA, in order (USER; DOC,
;   AN pp.12-13). A third write to a full FIFO is ignored (USER). The FIFO
;   holds two bytes in one-byte mode too (USER, against DOC, AN p.21: 1 or 2).
;   Empty reads: E4 and 96 as ULA, if an empty read gives the last write on
;   that side (INF, the later post): the calls here write the same bytes.
;   First host read after each reset, in sections 1 and 3: flagged valid
;   (USER). Value UNK. The reset is by *CODE 0, as there. If it is the last
;   parasite write, &0D both times (INF). ULA has 34, then 0D.
;
; C. R1 and R4. I, J, Q cleared first.
;   R1IN  a=status b=data c=status: bit 7 set in a, b=&5A, bit 7 clear in c
;         (DOC, AN pp.12, 14).
;   R4IN  the same, b=&A5 (DOC, AN pp.12, 14).
;   R4OUT a=parasite status b=host status c=host data: bit 6 clear in a, bit 7
;         set in b, c=&3C (DOC, AN p.14). R4OK a=host status b=parasite status:
;         bit 7 clear in a, bit 6 set in b.
;   IRQ   a=status b=status c=status: host sends &80 on R1 with I = 0, so bit 7
;         set in a and in b, some ms later (DOC, AN p.12). Then I = 1: the
;         Executive takes the byte, so bit 7 clear in c, with the program never
;         reading it (DOC, AN pp.12, 25; SRC, Kernel:898-909; tube.irq_wiring,
;         INF). &80 only clears the Escape flag (SRC, Middle:553-558).
;
; D. Tube reset by OSBYTE &88, with a known register 3. One-byte mode.
;   Each block: first host read flagged valid (USER), then an empty read.
;   RESET PH3 empty: first read &88, if it is the last parasite write (INF).
;   RESET PH3 one byte: first read &33 (USER, the later post).
;   RESET PH3 two bytes: first read &44 (USER, the later post).
;   Second read in each: &96, as in B (INF).
;   TFULL a=R1 status b=R4 status c=flags: bit 7 set in a and b. TCLR the same
;   after the reset: bit 7 clear in both (DOC, AN p.12), c the same (DOC).
;
; What it prints:
;   T19 TUBE v1, CMD, START, ADDR, EXPECT (as in T01), then T19 WORKING
;   then, at the end, every result, then T19 DONE
;
; Safety notes (rules in aes-notes section 14, rule 2a approved by the owner,
; 2 Nov 2026, in place of rule 2 for this program):
;   2a.1 LDRB and STRB only, at the word-spaced register addresses.
;   2a.2 User mode. No vector, handler or mode change.
;   2a.3 M must read 0 first, or it skips, and P too.
;   2a.4 Q = 0 before R4 is written. J = 0 before the host writes R4. I = 0
;        before the host writes R1, except the single &80.
;   2a.5 M and P are never set. T only from the host routine.
;   2a.6 Its two waits have count limits, &10000 passes each: under 0.2 s
;        together (SW p.32). SWIs wait on the host: a hang there is a result,
;        and T19 WORKING has already printed.
;   2a.7 No file call and no printing from T19 WORKING to the restore.
;   2a.8 The restore runs on every path past the check: reset, flags, USERV.
;   2a.9 Host memory: the routine at &900, and USERV, put back. Nothing else.
;   2a.10 It may end the run, so it runs last on its disc, after 17 and 18.
;   Rule 1: writes only own stack, buffer and variables. Rule 3: own stack.
;   Rule 7: no key press while it runs.
;   Expected run time: about 15 s, nearly all of it printing (INF). The first
;   run's 10 s on the emulator set this; everything above was written before.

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
Byte    *       &06
Word    *       &07
GetEnv  *       &10
Exit    *       &11

TUBE    *       &1000000                ; SRC, Kernel
R1STAT  *       0
R1DATA  *       4
R3STAT  *       16
R3DATA  *       20
R4STAT  *       24
R4DATA  *       28

H_CTRL  *       &E0                     ; host's page FE addresses
H_R3ST  *       &E4
H_R3    *       &E5
H_R4ST  *       &E6
H_R4    *       &E7

HOSTAT  *       &FFFF0900               ; the host routine's home, I/O side
USERVL  *       &FFFF0200               ; USERV, I/O side
USERVH  *       &FFFF0201
HOSTLO  *       &00                     ; the bytes USERV is given
HOSTHI  *       &09

ONEBYTE *       &10                     ; clear V
TWOBYTE *       &90                     ; set V
CLEARM  *       &08

; Host routine's X
U_RESET *       0
U_R3    *       1
U_R1    *       2
U_R4    *       3

; Record kinds below 8 are register 3 lines, printed in the ULA's form
OP_STAT *       0
OP_HRD  *       1
OP_PRD  *       2
OP_HWR  *       3
OP_PWR  *       4
OP_BAN  *       5
OP_RST  *       6
; Kinds from 8 are labelled lines: a, b, c
OP_LAB  *       8
L_FLAG  *       8
L_R1IN  *       9
L_R4IN  *       10
L_R4OUT *       11
L_R4OK  *       12
L_IRQ   *       13
L_TFULL *       14
L_TCLR  *       15

; Script codes
S_END   *       0
S_STAT  *       1
S_READ  *       2
S_WRITE *       3

WHO_H   *       0
WHO_P   *       1

        ORG     &1000

start
        LDR     SP, =stack_top

        SWI     WriteS
        =       "T19 TUBE v1",0
        ALIGN
        SWI     NewLine

        SWI     GetEnv
        MOV     R4, R0                  ; command string
        MOV     R5, R1                  ; RAM limit
        MOV     R6, R2                  ; start time (5 bytes)

        SWI     WriteS
        =       "T19 CMD   ",0
        ALIGN
        MOV     R0, R4
        SWI     Write0
        SWI     NewLine

        SWI     WriteS
        =       "T19 START ",0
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
        =       "T19 ADDR  code ",0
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
        LDR     R0, =records
        BL      phex
        SWI     WriteS
        =       "lim ",0
        ALIGN
        MOV     R0, R5
        BL      phex
        SWI     NewLine

        SWI     WriteS
        =       "T19 EXPECT about 15 s; results print at the end",0
        ALIGN
        SWI     NewLine

        MOV     R10, #TUBE
        LDR     R9, =records

; 2a.3: M and P must be clear, or nothing runs.
        BL      read_flags              ; R0 host's
        LDR     R1, =saved_flags
        STR     R0, [R1]
        TST     R0, #&28
        BEQ     flags_ok
        SWI     WriteS
        =       "T19 SKIPPED: M or P is set",0
        ALIGN
        SWI     NewLine
        B       finish
flags_ok

        SWI     WriteS
        =       "T19 WORKING",0
        ALIGN
        SWI     NewLine

        BL      install_host

; A. Flags
        MOV     R0, #0
        BL      flag_step               ; no write: as found
        MOV     R0, #&90                ; V
        BL      flag_pair
        MOV     R0, #&81                ; Q
        BL      flag_pair
        MOV     R0, #&82                ; I
        BL      flag_pair
        MOV     R0, #&84                ; J
        BL      flag_pair
        BL      flags_back
        LDR     R0, =saved_flags        ; a last line: the flags set again
        LDR     R0, [R0]
        ORR     R0, R0, #&80
        BL      flag_step

; B. Register 3, four sections, as the published test's order
        MOV     R0, #OP_BAN
        MOV     R1, #0
        BL      rec_only
        MOV     R4, #WHO_P
        MOV     R5, #WHO_H
        MOV     R6, #ONEBYTE
        BL      section

        MOV     R0, #OP_BAN
        MOV     R1, #1
        BL      rec_only
        MOV     R4, #WHO_H
        MOV     R5, #WHO_P
        MOV     R6, #ONEBYTE
        BL      section

        MOV     R0, #OP_BAN
        MOV     R1, #2
        BL      rec_only
        MOV     R4, #WHO_P
        MOV     R5, #WHO_H
        MOV     R6, #TWOBYTE
        BL      section

        MOV     R0, #OP_BAN
        MOV     R1, #3
        BL      rec_only
        MOV     R4, #WHO_H
        MOV     R5, #WHO_P
        MOV     R6, #TWOBYTE
        BL      section

; C. R1 and R4. 2a.4: Q, I and J clear first. One-byte mode.
        MOV     R0, #&17
        BL      control
        MOV     R0, #&17
        BL      flag_step

        MOV     R1, #U_R1
        MOV     R2, #&5A
        BL      user_call
        LDRB    R1, [R10, #R1STAT]
        LDRB    R2, [R10, #R1DATA]
        LDRB    R3, [R10, #R1STAT]
        MOV     R0, #L_R1IN
        BL      rec_abc

        MOV     R1, #U_R4
        MOV     R2, #&A5
        BL      user_call
        LDRB    R1, [R10, #R4STAT]
        LDRB    R2, [R10, #R4DATA]
        LDRB    R3, [R10, #R4STAT]
        MOV     R0, #L_R4IN
        BL      rec_abc

        MOV     R0, #&3C
        STRB    R0, [R10, #R4DATA]
        LDRB    R4, [R10, #R4STAT]
        MOV     R1, #H_R4ST
        BL      host_read
        MOV     R5, R0
        MOV     R1, #H_R4
        BL      host_read
        MOV     R3, R0
        MOV     R1, R4
        MOV     R2, R5
        MOV     R0, #L_R4OUT
        BL      rec_abc

        MOV     R1, #H_R4ST
        BL      host_read
        MOV     R1, R0
        LDRB    R2, [R10, #R4STAT]
        MOV     R3, #0
        MOV     R0, #L_R4OK
        BL      rec_abc

; The one interrupt: &80 on R1 with I clear, then I set. 2a.6: a limit.
        MOV     R1, #U_R1
        MOV     R2, #&80
        BL      user_call
        LDRB    R4, [R10, #R1STAT]
        MOV     R0, #&10000             ; some ms: the byte must stay
hold_it
        SUBS    R0, R0, #1
        BNE     hold_it
        LDRB    R5, [R10, #R1STAT]
        MOV     R0, #&82
        BL      control
        MOV     R0, #&10000
wait_irq
        LDRB    R6, [R10, #R1STAT]
        TST     R6, #&80
        BEQ     irq_seen
        SUBS    R0, R0, #1
        BNE     wait_irq
irq_seen
        MOV     R1, R4
        MOV     R2, R5
        MOV     R3, R6
        MOV     R0, #L_IRQ
        BL      rec_abc
        MOV     R0, #&02                ; I clear again
        BL      control

; D. Resets by OSBYTE &88, with register 3 known. One-byte mode (V clear).
        MOV     R0, #OP_BAN
        MOV     R1, #4
        BL      rec_only
        BL      empty_ph3
        BL      reset_read

        MOV     R0, #OP_BAN
        MOV     R1, #5
        BL      rec_only
        BL      empty_ph3
        MOV     R0, #&33
        STRB    R0, [R10, #R3DATA]
        BL      reset_read

        MOV     R0, #OP_BAN
        MOV     R1, #6
        BL      rec_only
        BL      empty_ph3
        MOV     R0, #&44
        STRB    R0, [R10, #R3DATA]
        MOV     R0, #&55
        STRB    R0, [R10, #R3DATA]
        BL      reset_read

; R1 and R4 full across a reset. I, J, Q are still clear.
        MOV     R1, #U_R1
        MOV     R2, #&11
        BL      user_call
        MOV     R1, #U_R4
        MOV     R2, #&22
        BL      user_call
        BL      read_flags
        MOV     R3, R0
        LDRB    R1, [R10, #R1STAT]
        LDRB    R2, [R10, #R4STAT]
        MOV     R0, #L_TFULL
        BL      rec_abc
        BL      tube_reset
        BL      read_flags
        MOV     R3, R0
        LDRB    R1, [R10, #R1STAT]
        LDRB    R2, [R10, #R4STAT]
        MOV     R0, #L_TCLR
        BL      rec_abc

; 2a.8: put it all back, and only then print.
        BL      tube_reset
        BL      flags_back
        BL      remove_host

        BL      print_all
finish
        SWI     WriteS
        =       "T19 DONE",0
        ALIGN
        SWI     NewLine
        SWI     Exit

; --------------------------
; section: as the published test: status, reset by *CODE 0, M clear, the mode,
; then the script. In: R4 who writes, R5 who reads, R6 the mode.
section
        STMFD   SP!, {R6, R7, LR}
        BL      log_status
        MOV     R0, #OP_RST
        MOV     R1, #0
        BL      rec_only
        ADR     R0, code_0
        SWI     CLI
        MOV     R0, #CLEARM
        BL      control
        MOV     R0, R6
        BL      control
        LDR     R6, =script
sect_next
        LDRB    R0, [R6], #1
        CMP     R0, #S_END
        LDMEQFD SP!, {R6, R7, PC}
        CMP     R0, #S_STAT
        BNE     sect_read
        BL      log_status
        B       sect_next
sect_read
        CMP     R0, #S_READ
        BNE     sect_write
        BL      do_read
        B       sect_next
sect_write
        LDRB    R7, [R6], #1
        BL      do_write
        B       sect_next

code_0  =       "CODE 0",13
        ALIGN

; do_read: R5 reads register 3, and the line is logged.
do_read
        STMFD   SP!, {LR}
        CMP     R5, #WHO_H
        BNE     rd_parasite
        MOV     R1, #H_R3
        BL      host_read
        MOV     R1, R0
        MOV     R0, #OP_HRD
        BL      log_line
        LDMFD   SP!, {PC}
rd_parasite
        LDRB    R1, [R10, #R3DATA]
        MOV     R0, #OP_PRD
        BL      log_line
        LDMFD   SP!, {PC}

; do_write: R4 writes R7 to register 3, and the line is logged.
do_write
        STMFD   SP!, {LR}
        CMP     R4, #WHO_H
        BNE     wr_parasite
        MOV     R1, #U_R3
        MOV     R2, R7
        BL      user_call
        MOV     R1, R7
        MOV     R0, #OP_HWR
        BL      log_line
        LDMFD   SP!, {PC}
wr_parasite
        STRB    R7, [R10, #R3DATA]
        MOV     R1, R7
        MOV     R0, #OP_PWR
        BL      log_line
        LDMFD   SP!, {PC}

; log_status: a line with no data.
log_status
        MOV     R0, #OP_STAT
        MOV     R1, #0
; log_line: R0 kind, R1 data. Reads both status bytes, parasite first, as the
; published test does.
log_line
        STMFD   SP!, {R3, LR}
        ORR     R3, R0, R1, LSL #8
        LDRB    R0, [R10, #R3STAT]
        ORR     R3, R3, R0, LSL #24
        MOV     R1, #H_R3ST
        BL      host_read
        ORR     R3, R3, R0, LSL #16
        BL      put
        LDMFD   SP!, {R3, PC}

; empty_ph3: the host reads register 3 twice, leaving it empty; not logged.
empty_ph3
        STMFD   SP!, {LR}
        MOV     R1, #H_R3
        BL      host_read
        MOV     R1, #H_R3
        BL      host_read
        LDMFD   SP!, {PC}

; reset_read: reset, then status, and two host reads, each logged.
reset_read
        STMFD   SP!, {R5, LR}
        BL      tube_reset
        MOV     R0, #OP_RST
        MOV     R1, #0
        BL      rec_only
        BL      log_status
        MOV     R5, #WHO_H
        BL      do_read
        BL      do_read
        LDMFD   SP!, {R5, PC}

; flag_pair: R0 = &80 + bit: set it, log, clear it, log.
flag_pair
        STMFD   SP!, {R4, LR}
        MOV     R4, R0
        BL      control
        MOV     R0, R4
        BL      flag_step
        BIC     R4, R4, #&80
        MOV     R0, R4
        BL      control
        MOV     R0, R4
        BL      flag_step
        LDMFD   SP!, {R4, PC}

; flag_step: a FLAG line. In: R0 the value written, for the line.
flag_step
        STMFD   SP!, {R4, LR}
        MOV     R4, R0
        BL      read_flags
        MOV     R3, R0                  ; host's
        LDRB    R2, [R10, #R1STAT]
        AND     R2, R2, #&3F            ; parasite's
        MOV     R1, R4
        MOV     R0, #L_FLAG
        BL      rec_abc
        LDMFD   SP!, {R4, PC}

; flags_back: M V J I Q as found. M was found clear, and P is never touched.
flags_back
        STMFD   SP!, {LR}
        MOV     R0, #&1F
        BL      control
        LDR     R0, =saved_flags
        LDR     R0, [R0]
        AND     R0, R0, #&17
        ORR     R0, R0, #&80
        BL      control
        LDMFD   SP!, {PC}

; read_flags: the host's control bits, in R0.
read_flags
        STMFD   SP!, {LR}
        MOV     R1, #H_CTRL
        BL      host_read
        AND     R0, R0, #&3F
        LDMFD   SP!, {PC}

; host_read: OSBYTE 150. In: R1 the page FE address. Out: R0 the value.
host_read
        MOV     R0, #150
        MOV     R2, #0
        SWI     Byte
        MOV     R0, R2
        MOV     PC, LR

; control: OSBYTE 151 to the control register. In: R0 the value.
control
        MOV     R2, R0
        MOV     R0, #151
        MOV     R1, #H_CTRL
        SWI     Byte
        MOV     PC, LR

; user_call: OSBYTE &88 to the host routine. In: R1 its X, R2 its Y.
user_call
        MOV     R0, #&88
        SWI     Byte
        MOV     PC, LR

tube_reset
        STMFD   SP!, {LR}
        MOV     R1, #U_RESET
        MOV     R2, #0
        BL      user_call
        LDMFD   SP!, {PC}

; install_host: keep USERV, then the routine at &900, then USERV to it.
install_host
        STMFD   SP!, {R4-R6, LR}
        LDR     R1, =block
        LDR     R0, =USERVL
        STR     R0, [R1]
        MOV     R0, #5
        SWI     Word
        LDR     R1, =block
        LDRB    R4, [R1, #4]
        LDR     R0, =USERVH
        STR     R0, [R1]
        MOV     R0, #5
        SWI     Word
        LDR     R1, =block
        LDRB    R5, [R1, #4]
        LDR     R0, =old_userv
        ORR     R4, R4, R5, LSL #8
        STR     R4, [R0]

        LDR     R4, =host_code
        LDR     R5, =HOSTAT
        LDR     R6, =host_end
inst_next
        LDRB    R0, [R4], #1
        MOV     R2, R5
        BL      poke_host
        ADD     R5, R5, #1
        CMP     R4, R6
        BNE     inst_next

        LDR     R2, =USERVL
        MOV     R0, #HOSTLO
        BL      poke_host
        LDR     R2, =USERVH
        MOV     R0, #HOSTHI
        BL      poke_host
        LDMFD   SP!, {R4-R6, PC}

remove_host
        STMFD   SP!, {R4, LR}
        LDR     R0, =old_userv
        LDR     R4, [R0]
        LDR     R2, =USERVL
        AND     R0, R4, #255
        BL      poke_host
        LDR     R2, =USERVH
        MOV     R0, R4, LSR #8
        BL      poke_host
        LDMFD   SP!, {R4, PC}

; poke_host: OSWORD 6. In: R0 the byte, R2 the host's address.
poke_host
        LDR     R1, =block
        STR     R2, [R1]
        STRB    R0, [R1, #4]
        MOV     R0, #6
        SWI     Word
        MOV     PC, LR

; The host routine, 6502, at &900. X picks the job, Y is the byte. Absolute
; stores, and T set and cleared within one call (DOC, AN pp.12-13).
host_code
        =       &E0,&00                 ; &900 CPX #0
        =       &F0,&0D                 ; &902 BEQ &911
        =       &E0,&01                 ; &904 CPX #1
        =       &F0,&14                 ; &906 BEQ &91C
        =       &E0,&02                 ; &908 CPX #2
        =       &F0,&14                 ; &90A BEQ &920
        =       &E0,&03                 ; &90C CPX #3
        =       &F0,&14                 ; &90E BEQ &924
        =       &60                     ; &910 RTS
        =       &A9,&C0                 ; &911 LDA #&C0   reset: T set
        =       &8D,&E0,&FE             ; &913 STA &FEE0
        =       &A9,&40                 ; &916 LDA #&40   T clear
        =       &8D,&E0,&FE             ; &918 STA &FEE0
        =       &60                     ; &91B RTS
        =       &8C,&E5,&FE             ; &91C STY &FEE5  register 3
        =       &60                     ; &91F RTS
        =       &8C,&E1,&FE             ; &920 STY &FEE1  register 1
        =       &60                     ; &923 RTS
        =       &8C,&E7,&FE             ; &924 STY &FEE7  register 4
        =       &60                     ; &927 RTS
host_end
        ALIGN

; --------------------------
; Records, one word each. rec_only: R0 kind, R1 its one byte.
rec_only
        STMFD   SP!, {R3, LR}
        ORR     R3, R0, R1, LSL #8
        BL      put
        LDMFD   SP!, {R3, PC}

; rec_abc: R0 kind, R1 a, R2 b, R3 c.
rec_abc
        STMFD   SP!, {R3, LR}
        ORR     R3, R0, R3, LSL #24
        ORR     R3, R3, R1, LSL #8
        ORR     R3, R3, R2, LSL #16
        BL      put
        LDMFD   SP!, {R3, PC}

; put: R3 into the buffer, and at the end of it, nowhere: rule 1.
put
        LDR     R12, =records_end
        CMP     R9, R12
        STRCC   R3, [R9], #4
        MOV     PC, LR

; --------------------------
; print_all: every record, in order.
print_all
        STMFD   SP!, {LR}
        LDR     R8, =records
pr_next
        CMP     R8, R9
        LDMCSFD SP!, {PC}
        LDR     R4, [R8], #4
        AND     R0, R4, #255
        CMP     R0, #OP_LAB
        BCS     pr_label
        CMP     R0, #OP_BAN
        BEQ     pr_banner
        CMP     R0, #OP_RST
        BEQ     pr_reset
        BL      pr_r3
        B       pr_next
pr_reset
        SWI     WriteS
        =       "T19 TUBE RESET",0
        ALIGN
        SWI     NewLine
        B       pr_next
pr_banner
        MOV     R0, R4, LSR #8
        AND     R0, R0, #255
        LDR     R1, =banners
        LDR     R0, [R1, R0, LSL #2]
        SWI     WriteS
        =       "T19 ",0
        ALIGN
        SWI     Write0
        SWI     NewLine
        B       pr_next
pr_label
        SUB     R0, R0, #OP_LAB
        LDR     R1, =labels
        LDR     R0, [R1, R0, LSL #2]
        SWI     WriteS
        =       "T19 ",0
        ALIGN
        SWI     Write0
        MOV     R0, R4, LSR #8
        BL      phex2
        MOV     R0, R4, LSR #16
        BL      phex2
        MOV     R0, R4, LSR #24
        BL      phex2
        SWI     NewLine
        B       pr_next

; pr_r3: a register 3 line, in the ULA's own form.
pr_r3
        STMFD   SP!, {LR}
        SWI     WriteS
        =       "T19 ",0
        ALIGN
        AND     R5, R4, #255
        LDR     R1, =verbs
        LDR     R0, [R1, R5, LSL #2]
        SWI     Write0
        CMP     R5, #OP_STAT
        BNE     pr_data
        SWI     WriteS
        =       "        ",0
        ALIGN
        B       pr_flags
pr_data
        SWI     WriteS
        =       " data=",0
        ALIGN
        MOV     R0, R4, LSR #8
        AND     R0, R0, #255
        BL      hex2
pr_flags
        SWI     WriteS
        =       " hdav=",0
        ALIGN
        MOV     R0, R4, LSR #23
        BL      bit0
        SWI     WriteS
        =       " hsav=",0
        ALIGN
        MOV     R0, R4, LSR #22
        BL      bit0
        SWI     WriteS
        =       " pnmi=",0
        ALIGN
        MOV     R0, R4, LSR #31
        BL      bit0
        SWI     WriteS
        =       " psav=",0
        ALIGN
        MOV     R0, R4, LSR #30
        BL      bit0
        SWI     NewLine
        LDMFD   SP!, {PC}

bit0
        AND     R0, R0, #1
        ADD     R0, R0, #"0"
        SWI     WriteC
        MOV     PC, LR

; phex2: "&", R0's low byte in hex, a space.
phex2
        STMFD   SP!, {R0, LR}
        SWI     &100+"&"
        LDMFD   SP!, {R0}
        AND     R0, R0, #255
        BL      hex2
        SWI     &100+" "
        LDMFD   SP!, {PC}

; hex2: R0 as two hex digits. Uses R0 to R2.
hex2
        STMFD   SP!, {LR}
        MOV     R1, R0
        MOV     R2, #4
hex2_digit
        MOV     R0, R1, LSR R2
        AND     R0, R0, #&F
        ADD     R0, R0, #"0"
        CMP     R0, #"9"
        ADDHI   R0, R0, #7
        SWI     WriteC
        SUBS    R2, R2, #4
        BPL     hex2_digit
        LDMFD   SP!, {PC}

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
; Text and tables.
script
        =       S_STAT,S_READ
        =       S_STAT,S_WRITE,&11,S_READ,S_READ
        =       S_STAT,S_WRITE,&22,S_WRITE,&33,S_READ,S_READ,S_READ
        =       S_STAT,S_WRITE,&44,S_WRITE,&55,S_WRITE,&66
        =       S_READ,S_READ,S_READ,S_READ
        =       S_STAT,S_WRITE,&77,S_READ,S_WRITE,&88,S_READ,S_READ
        =       S_STAT,S_WRITE,&99,S_WRITE,&AA,S_READ,S_WRITE,&BB
        =       S_READ,S_READ,S_READ
        =       S_END
        ALIGN

verbs   &       v_stat, v_hrd, v_prd, v_hwr, v_pwr
v_stat  =       "status         ",0
v_hrd   =       "host read      ",0
v_prd   =       "parasite read  ",0
v_hwr   =       "host write     ",0
v_pwr   =       "parasite write ",0
        ALIGN

banners &       b_0, b_1, b_2, b_3, b_4, b_5, b_6
b_0     =       "Testing PH3 in One Byte Mode (Type 0)",0
b_1     =       "Testing HP3 in One Byte Mode (Type 1)",0
b_2     =       "Testing PH3 in Two Byte Mode (Type 2)",0
b_3     =       "Testing HP3 in Two Byte Mode (Type 3)",0
b_4     =       "RESET PH3 empty",0
b_5     =       "RESET PH3 one byte",0
b_6     =       "RESET PH3 two bytes",0
        ALIGN

labels  &       l_flag, l_r1in, l_r4in, l_r4out, l_r4ok, l_irq, l_tfull, l_tclr
l_flag  =       "FLAG  ",0
l_r1in  =       "R1IN  ",0
l_r4in  =       "R4IN  ",0
l_r4out =       "R4OUT ",0
l_r4ok  =       "R4OK  ",0
l_irq   =       "IRQ   ",0
l_tfull =       "TFULL ",0
l_tclr  =       "TCLR  ",0
        ALIGN

; --------------------------
; Data (inside the program image).
saved_flags &   0
old_userv &     0
block   &       0, 0
records %       4*256
records_end
stack   %       &200
stack_top
code_end

        END
