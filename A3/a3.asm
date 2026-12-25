; a3.asm
; Assignment 3 - 1 Hz binary counter controlled by the proximity detector

        ORG     0100H
        INCLUDE PATCALLS.INC

; --- Set up the data segment ---

        MOV     AX,0080H
        MOV     DS,AX

; --- Port 1 direction: bit 0 (EN) and bit 6 (UTX) are outputs ---

        MOV     AL,41H          ; 0100 0001: bits 0 and 6 out, others in (URX)
        OUT     UPORT1CTL,AL    ; write it to the Port 1 control register

; --- Transmitter on, DAC off ---

        MOV     AL,41H          ; UTX (bit 6) = 1 -> transmitter on
        OUT     UPORT1,AL       ; EN (bit 0) = 1 -> DAC off, motor stays still

; --- Port 2 as output: it drives the LEDs ---

        MOV     AL,03H          ; mode 03H: Port 2 is an output
        OUT     UMODEREG,AL     ; write to the MUART mode register

; --- Start the counter at 0 ---

        MOV     AL,0            ; AL = 0
        MOV     [COUNTER],AL    ; counter = 0
        OUT     UPORT2,AL       ; all LEDs off

; --- Main loop: count only while an object is in front ---

WATCH_SENSOR:

        CALL    READ_SENSOR     ; AL = 1 object, AL = 0 no object
        CMP     AL,1            ; is there an object?
        JNE     WATCH_SENSOR    ; no -> don't count, keep the value, look again
        MOV     AL,[TENTHS_PER_SEC] ; wait 1 second
        MOV     [TENTHS_LEFT],AL ; 10 steps of 100 ms left

WAIT_STEP:

        MOV     BX,[TENTH_MS]   ; BX = 100 ms
        MOV     AH,10H          ; AH = 10H: WTNMS, wait BX milliseconds
        INT     28H
        CALL    READ_SENSOR     ; is the object still there?
        CMP     AL,1
        JNE     WATCH_SENSOR    ; gone -> this second does not count
        DEC     BYTE PTR [TENTHS_LEFT] ; one 100 ms step done
        JNZ     WAIT_STEP       ; more steps -> wait again
        INC     BYTE PTR [COUNTER] ; counter + 1 (FFH + 1 -> 00H)
        MOV     AL,[COUNTER]    ; AL = new counter value
        OUT     UPORT2,AL       ; show it on the LEDs in binary
        JMP     WATCH_SENSOR    ; go on for ever (EXIT would reset the ports)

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

COUNTER        DB      0        ; the binary counter shown on Port 2
TENTHS_PER_SEC DB      10       ; 10 x 100 ms = 1 second
TENTHS_LEFT    DB      0        ; 100 ms steps left in this second
TENTH_MS       DW      100      ; one step in ms (loaded into BX)
SAMPLES        DW      200      ; URX reads per check
