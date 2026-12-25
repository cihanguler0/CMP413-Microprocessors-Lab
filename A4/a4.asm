; a4.asm
; Assignment 4 - Piezo sounder alarm using the proximity detector

        ORG     0100H
        INCLUDE PATCALLS.INC

; --- Set up the data segment ---

        MOV     AX,0080H
        MOV     DS,AX
        MOV     AL,61H          ; 0110 0001: bits 0, 5, 6 out, others in (URX)
        OUT     UPORT1CTL,AL    ; write it to the Port 1 control register
        MOV     AL,41H          ; UTX = 1, PZO = 0, EN = 1 (DAC off)
        OUT     UPORT1,AL       ; write to Port 1 data

; --- Main loop: sound the alarm only while an object is in front ---

WATCH_SENSOR:

        CALL    READ_SENSOR     ; AL = 1 object, AL = 0 no object
        CMP     AL,1            ; is there an object?
        JNE     WATCH_SENSOR    ; no -> stay quiet, look again
        MOV     DX,[BEEP_CYCLES] ; DX = periods left in this beep

BEEP_CYCLE:

        MOV     AL,61H          ; PZO = 1 (UTX and EN stay 1)
        OUT     UPORT1,AL       ; piezo high
        CALL    DELAY           ; wait half a period
        MOV     AL,41H          ; PZO = 0
        OUT     UPORT1,AL       ; piezo low
        CALL    DELAY           ; wait half a period
        DEC     DX              ; one period done
        JNZ     BEEP_CYCLE      ; more periods -> go on
        MOV     BX,[GAP_MS]     ; BX = length of the gap in ms
        MOV     AH,10H          ; AH = 10H: WTNMS, wait BX milliseconds
        INT     28H
        JMP     WATCH_SENSOR    ; look again (EXIT would reset the ports)

DELAY:

        MOV     CX,[HALF_COUNT] ; CX = loop rounds for half a period

DELAY_LOOP:

        LOOP    DELAY_LOOP      ; CX = CX - 1, repeat until CX = 0
        RET

READ_SENSOR:

        MOV     CX,[SAMPLES]    ; CX = how many times to read URX

NEXT_SAMPLE:

        IN      AL,UPORT1       ; read Port 1
        TEST    AL,80H          ; look only at bit 7 (URX)
        JZ      OBJECT_FOUND    ; URX = 0 -> echo -> object
        LOOP    NEXT_SAMPLE     ; URX = 1 -> read again
        MOV     AL,0            ; no 0 seen in all reads -> no object
        RET

OBJECT_FOUND:

        MOV     AL,1            ; object in front
        RET

; --- Data ---

BEEP_CYCLES    DW      200      ; periods in one beep (200 x 1 ms = 200 ms)
HALF_COUNT     DW      400      ; LOOP rounds for half a period (about 0.5 ms)
GAP_MS         DW      200      ; quiet time between beeps in ms
SAMPLES        DW      200      ; URX reads per check
