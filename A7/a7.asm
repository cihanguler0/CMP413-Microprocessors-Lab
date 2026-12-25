; a7.asm
; Assignment 7 - An organ with the keypad and the piezo sounder

        ORG     0100H
        INCLUDE PATCALLS.INC

        MOV     AX,0080H        ; set up the data segment
        MOV     DS,AX
        MOV     AL,21H          ; 0010 0001: bits 0 and 5 out, others in
        OUT     UPORT1CTL,AL    ; write it to the Port 1 control register
        MOV     AL,01H          ; EN = 1 (DAC off), PZO = 0 (quiet)
        OUT     UPORT1,AL       ; write to Port 1 data

; --- Main loop: wait for a key, play its note ---

READ_KEY:

        MOV     AH,0EH          ; AH = 0EH: GETIN, read a key into AL
        INT     28H
        CMP     AL,0FFH         ; FFH = no key pressed
        JE      READ_KEY        ; no key -> look again
        CALL    PRINT_KEY       ; show the key code on the display
        CALL    KEY_TO_NUMBER   ; AL = 1..15 for keys 1..F, 0 = not a note
        CMP     AL,0            ; is it a note key?
        JE      READ_KEY        ; no -> ignore it
        MOV     BL,AL           ; BX = key number (1..15)
        MOV     BH,0
        DEC     BX              ; BX = 0..14 (tables start with key 1)
        SHL     BX,1            ; BX = BX x 2 (each table entry is a word)
        MOV     AX,[HALF_TABLE+BX]  ; AX = LOOP rounds for half a period
        MOV     [HALF_NOW],AX
        MOV     AX,[CYCLE_TABLE+BX] ; AX = periods in 300 ms
        MOV     [CYCLES_NOW],AX
        MOV     DX,[CYCLES_NOW] ; DX = periods left

PLAY_CYCLE:

        MOV     AL,21H          ; PZO = 1 (EN stays 1)
        OUT     UPORT1,AL       ; piezo high
        CALL    HALF_DELAY      ; wait half a period
        MOV     AL,01H          ; PZO = 0
        OUT     UPORT1,AL       ; piezo low
        CALL    HALF_DELAY      ; wait half a period
        DEC     DX              ; one period done
        JNZ     PLAY_CYCLE      ; more periods -> go on
        JMP     READ_KEY        ; note finished, wait for the next key

; HALF_DELAY: waits half a period of the current note.

HALF_DELAY:

        MOV     CX,[HALF_NOW]   ; CX = loop rounds for this note

COUNT_DOWN:

        LOOP    COUNT_DOWN      ; CX = CX - 1, repeat until CX = 0
        RET

; KEY_TO_NUMBER: turns a key code in AL into a note number.

KEY_TO_NUMBER:

        CMP     AL,0FH          ; 00H..0FH: already a number
        JBE     KEY_DONE        ; (00H = key 0, not a note)
        CMP     AL,'1'
        JB      WRONG_KEY       ; below '1' -> not a note
        CMP     AL,'9'
        JBE     KEY_DIGIT       ; '1'..'9'
        CMP     AL,'A'
        JB      WRONG_KEY       ; between '9' and 'A' -> not a note
        CMP     AL,'F'
        JA      WRONG_KEY       ; after 'F' -> not a note
        SUB     AL,37H          ; 'A' (41H) -> 0AH ... 'F' (46H) -> 0FH
        RET

KEY_DIGIT:

        SUB     AL,30H          ; '1' (31H) -> 01H ... '9' (39H) -> 09H
        RET

WRONG_KEY:

        MOV     AL,0            ; not a note key

KEY_DONE:

        RET

; PRINT_KEY: writes "n xx" with the raw key code in AL.

PRINT_KEY:

        PUSH    AX              ; keep the key code
        MOV     AH,12H          ; AH = 12H: CLRSCR
        INT     28H
        MOV     AL,'N'          ; label: N (shows as "n")
        MOV     AH,0CH          ; AH = 0CH: WRCHAR
        INT     28H
        MOV     AL,' '          ; a space
        MOV     AH,0CH          ; WRCHAR
        INT     28H
        POP     AX              ; AL = key code again
        PUSH    AX
        MOV     AH,0DH          ; AH = 0DH: WRBYTE, two hex digits
        INT     28H
        POP     AX              ; give the key code back in AL
        RET

; --- Data ---

; LOOP rounds for half a period (one round is about 1.26 us)
;                   1    2    3    4    5    6    7    8
HALF_TABLE  DW   2723,2424,2285,2029,1807,1616,1489,1357
;                   9    A    B    C    D    E    F
            DW   1220,1139,1014, 904, 807, 760, 666

; Periods in 300 ms (0.3 x frequency)

CYCLE_TABLE DW     44,  49,  52,  59,  66,  74,  80,  88
            DW     98, 105, 118, 132, 148, 157, 179

HALF_NOW    DW      0           ; half period of the note being played
CYCLES_NOW  DW      0           ; periods of the note being played
