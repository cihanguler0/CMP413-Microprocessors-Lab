; a5.asm
; Assignment 5 - Motor speed set by the potentiometer (ADC -> DAC)

        ORG     0100H
        INCLUDE PATCALLS.INC

        MOV     AX,0080H        ; set up the data segment
        MOV     DS,AX
        MOV     AL,0BH          ; 0000 1011: bits 0, 1, 3 out, others in (BSY)
        OUT     UPORT1CTL,AL    ; write it to the Port 1 control register
        MOV     AL,0BH          ; EN = 1, WR = 1, RD = 1
        OUT     UPORT1,AL       ; write to Port 1 data

; --- Main loop: read the potentiometer, drive the motor, show the value ---

MAIN_CYCLE:

        CALL    READ_ADC        ; POT_VALUE = potentiometer (00H..FFH)
        CALL    WRITE_DAC       ; motor speed = POT_VALUE
        CALL    PRINT_POT       ; show it on the display if it changed
        JMP     MAIN_CYCLE      ; for ever (EXIT would stop the motor)

; READ_ADC: one analog to digital conversion.

READ_ADC:

        MOV     AL,00H          ; mode 00H: Port 2 is an input (ADC)
        OUT     UMODEREG,AL
        MOV     AL,09H          ; WR = 0 (EN = 1, RD = 1)
        OUT     UPORT1,AL
        MOV     AL,0BH          ; WR = 1 again -> conversion starts
        OUT     UPORT1,AL

WAIT_BSY:

        IN      AL,UPORT1       ; read Port 1
        TEST    AL,04H          ; look only at bit 2 (BSY)
        JZ      WAIT_BSY        ; BSY = 0 -> still converting, wait
        MOV     AL,03H          ; RD = 0 (EN = 1, WR = 1) -> ADC output on
        OUT     UPORT1,AL
        IN      AL,UPORT2       ; AL = result of the conversion
        MOV     [POT_VALUE],AL  ; save it
        MOV     AL,0BH          ; RD = 1 -> ADC output off
        OUT     UPORT1,AL
        RET

; WRITE_DAC: sends POT_VALUE to the DAC, so to the motor.

WRITE_DAC:

        MOV     AL,03H          ; mode 03H: Port 2 is an output (DAC)
        OUT     UMODEREG,AL
        MOV     AL,0AH          ; EN = 0 -> DAC takes the new value
        OUT     UPORT1,AL
        MOV     AL,[POT_VALUE]  ; AL = new motor speed
        OUT     UPORT2,AL       ; write it to the DAC
        MOV     AL,0BH          ; EN = 1 -> DAC holds this value
        OUT     UPORT1,AL
        RET

; PRINT_POT: writes "P xx" on the display, but only when the value changes.

PRINT_POT:

        MOV     AL,[POT_VALUE]  ; AL = value just read
        MOV     AH,0            ; AX = 00xxH
        CMP     AX,[SHOWN_VALUE] ; same as on the display?
        JE      DISPLAY_END     ; yes -> nothing to do
        MOV     [SHOWN_VALUE],AX ; remember what we show
        MOV     AH,12H          ; AH = 12H: CLRSCR
        INT     28H
        MOV     AL,'P'          ; label: P = potentiometer
        MOV     AH,0CH          ; AH = 0CH: WRCHAR
        INT     28H
        MOV     AL,' '          ; a space
        MOV     AH,0CH          ; WRCHAR
        INT     28H
        MOV     AL,[POT_VALUE]  ; the value
        MOV     AH,0DH          ; AH = 0DH: WRBYTE, two hex digits
        INT     28H

DISPLAY_END:

        RET

; --- Data ---

POT_VALUE      DB      0        ; last value read from the ADC
SHOWN_VALUE    DW      0FFFFH   ; value on the display (FFFFH = nothing yet)
