; a9.asm
; Assignment 9 - Motor speed set by the potentiometer, revolutions per
;                second measured with MUART Timer 1 and shown on the display

        ORG     0100H
        INCLUDE PATCALLS.INC

; --- Put the Timer 1 ISR into the vector table (vector 25H) ---

        CLI                     ; no interrupts while we set things up
        MOV     AX,0000H
        MOV     DS,AX           ; DS = 0000 -> the vector table
        MOV     WORD PTR [0094H],OFFSET TIMER_HANDLER ; 25H x 4 = 0094H: offset
        MOV     [0096H],CS                            ;                  segment
        MOV     AX,0080H
        MOV     DS,AX           ; DS = 0080H again -> our data
        IN      AL,42H          ; read the 8259 mask
        AND     AL,0DFH         ; 1101 1111: clear bit 5 (IR5)
        OUT     42H,AL          ; write the new mask
        MOV     AL,0BH          ; 0000 1011: bits 0, 1, 3 out, others in
        OUT     UPORT1CTL,AL
        MOV     AL,0BH          ; EN = 1, WR = 1, RD = 1
        OUT     UPORT1,AL
        IN      AL,UPORT1       ; first DSC level for edge detection
        AND     AL,10H          ; keep bit 4 (DSC)
        MOV     [LAST_DSC],AL
        MOV     AL,03H          ; 8086 mode = 1, FRQ = 1 (1 kHz)
        OUT     UCRREG1,AL      ; MUART command register 1
        MOV     AL,[TIMER_STEPS] ; 250
        OUT     UTIMER1,AL      ; Timer 1 starts counting down
        MOV     AL,01H          ; bit 0: Timer 1 may interrupt
        OUT     UIRQEN,AL
        STI                     ; interrupts may come now

; --- Main loop: pot -> motor, count disc pulses, show new results ---

MAIN_LOOP:

        CALL    READ_ADC        ; POT_VALUE = potentiometer
        CALL    SET_MOTOR       ; motor speed = POT_VALUE
        CALL    COUNT_EDGE      ; PULSE_COUNT + 1 on a DSC rising edge
        CMP     BYTE PTR [NEW_RESULT],0 ; has one second passed?
        JE      MAIN_LOOP       ; no -> go on
        MOV     BYTE PTR [NEW_RESULT],0 ; yes -> clear the flag
        MOV     AX,[PULSES_PER_SEC] ; pulses in the last second
        SHR     AX,1            ; 2 pulses per turn -> AX = revolutions
        MOV     [REVS_PER_SEC],AX
        CALL    DISPLAY_SPEED   ; "r xxxx" on the display
        JMP     MAIN_LOOP       ; for ever (EXIT would stop the motor)

; READ_ADC: one analog to digital conversion -> POT_VALUE.

READ_ADC:

        MOV     AL,00H          ; mode 00H: Port 2 is an input (ADC)
        OUT     UMODEREG,AL
        MOV     AL,09H          ; WR = 0 (EN = 1, RD = 1)
        OUT     UPORT1,AL
        MOV     AL,0BH          ; WR = 1 again -> conversion starts
        OUT     UPORT1,AL

WAIT_BSY:

        IN      AL,UPORT1       ; read Port 1
        TEST    AL,04H          ; bit 2 (BSY)
        JZ      WAIT_BSY        ; still converting -> wait
        MOV     AL,03H          ; RD = 0 -> ADC output on
        OUT     UPORT1,AL
        IN      AL,UPORT2       ; AL = result
        MOV     [POT_VALUE],AL
        MOV     AL,0BH          ; RD = 1 -> ADC output off
        OUT     UPORT1,AL
        RET

; SET_MOTOR: sends POT_VALUE to the DAC (the motor).

SET_MOTOR:

        MOV     AL,03H          ; mode 03H: Port 2 is an output (DAC)
        OUT     UMODEREG,AL
        MOV     AL,0AH          ; EN = 0 -> DAC takes the new value
        OUT     UPORT1,AL
        MOV     AL,[POT_VALUE]
        OUT     UPORT2,AL
        MOV     AL,0BH          ; EN = 1 -> DAC holds it
        OUT     UPORT1,AL
        RET

; COUNT_EDGE: reads DSC once; on a 0 -> 1 change adds 1 to PULSE_COUNT.

COUNT_EDGE:

        IN      AL,UPORT1       ; read Port 1
        AND     AL,10H          ; AL = DSC level (00H or 10H)
        CMP     AL,[LAST_DSC]   ; changed?
        JE      EDGE_DONE       ; no
        MOV     [LAST_DSC],AL   ; remember the new level
        CMP     AL,10H          ; did it go up?
        JNE     EDGE_DONE       ; no, it went down
        INC     WORD PTR [PULSE_COUNT] ; a new pulse

EDGE_DONE:

        RET

; DISPLAY_SPEED: writes "r" and REVS_PER_SEC in hex.

DISPLAY_SPEED:

        MOV     AH,12H          ; CLRSCR
        INT     28H
        MOV     AL,'R'          ; label: R = revolutions (shows as "r")
        MOV     AH,0CH          ; WRCHAR
        INT     28H
        MOV     AL,' '
        MOV     AH,0CH
        INT     28H
        MOV     AL,[REVS_PER_SEC+1] ; high byte
        MOV     AH,0DH          ; WRBYTE
        INT     28H
        MOV     AL,[REVS_PER_SEC] ; low byte
        MOV     AH,0DH
        INT     28H
        RET

; TIMER_HANDLER: runs every 250 ms (Timer 1 -> MUART -> IR5 -> INT 25H).

TIMER_HANDLER:

        PUSH    AX              ; keep the registers we use
        PUSH    DS
        MOV     AX,0080H
        MOV     DS,AX           ; our data segment
        IN      AL,UIRQADR      ; acknowledge the MUART interrupt
        MOV     AL,[TIMER_STEPS]
        OUT     UTIMER1,AL      ; one-shot timer: load it again
        MOV     AL,01H
        OUT     UIRQEN,AL       ; let Timer 1 interrupt again
        DEC     BYTE PTR [TICKS_LEFT] ; one 250 ms step done
        JNZ     TIMER_DONE      ; not yet 1 second
        MOV     BYTE PTR [TICKS_LEFT],4 ; start the next second
        MOV     AX,[PULSE_COUNT] ; pulses in this second
        MOV     [PULSES_PER_SEC],AX
        MOV     WORD PTR [PULSE_COUNT],0 ; count from 0 again
        MOV     BYTE PTR [NEW_RESULT],1 ; tell the main loop

TIMER_DONE:

        MOV     AL,20H          ; EOI to the 8259
        OUT     40H,AL
        POP     DS
        POP     AX
        IRET

; --- Data ---

TIMER_STEPS    DB      250      ; Timer 1 steps (1 kHz -> 250 ms)
TICKS_LEFT     DB      4        ; 250 ms steps left in this second
NEW_RESULT     DB      0        ; 1 = a new result is ready
POT_VALUE      DB      0        ; last ADC value (motor speed)
LAST_DSC       DB      0        ; last DSC level (00H or 10H)
PULSE_COUNT    DW      0        ; pulses counted in this second
PULSES_PER_SEC DW      0        ; pulses in the last full second
REVS_PER_SEC   DW      0        ; revolutions in the last full second