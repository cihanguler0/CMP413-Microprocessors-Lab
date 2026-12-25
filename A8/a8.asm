; a8.asm
; Assignment 8 - Interrupts with the 8259: NO INT / IR0 INT / IR1 INT

        ORG     0100H
        INCLUDE PATCALLS.INC

        CLI                     ; no interrupts while we set things up
        MOV     AX,0000H
        MOV     DS,AX           ; DS = 0000 -> the vector table
        MOV     WORD PTR [0080H],OFFSET IR0_ISR ; IR0 (vector 20H): offset
        MOV     [0082H],CS                      ;                   segment
        MOV     WORD PTR [0084H],OFFSET IR1_ISR ; IR1 (vector 21H): offset
        MOV     [0086H],CS                      ;                   segment
        MOV     AX,0080H
        MOV     DS,AX           ; DS = 0080H again -> our data
        IN      AL,42H          ; read the 8259 mask (1 = input closed)
        AND     AL,0FCH         ; 1111 1100: clear bit 0 (IR0) and bit 1 (IR1)
        OUT     42H,AL          ; write the new mask
        STI                     ; interrupts may come now

; --- Main loop: show a new message when WHICH_INT changes ---

MAIN_LOOP:

        MOV     AL,[WHICH_INT]  ; 0 = none, 1 = IR0, 2 = IR1
        CMP     AL,[SHOWN_INT]  ; already on the display?
        JE      MAIN_LOOP       ; yes -> nothing to do
        MOV     [SHOWN_INT],AL  ; remember what we show
        MOV     SI,OFFSET MSG_NO ; start with "NO INT"
        CMP     AL,1
        JNE     CHECK_IR1       ; not IR0 -> maybe IR1
        MOV     SI,OFFSET MSG_IR0 ; 1 -> "IR0 INT"

CHECK_IR1:

        CMP     AL,2
        JNE     DISPLAY_IT
        MOV     SI,OFFSET MSG_IR1 ; 2 -> "IR1 INT"

DISPLAY_IT:

        CALL    PRINT_MSG       ; write the message at SI
        JMP     MAIN_LOOP       ; for ever

; PRINT_MSG: clears the display and writes the text at SI until a 0 byte.

PRINT_MSG:

        MOV     AH,12H          ; AH = 12H: CLRSCR
        INT     28H

NEXT_CHAR:

        MOV     AL,[SI]         ; AL = next character
        CMP     AL,0            ; end of the text?
        JE      PRINT_DONE
        PUSH    SI              ; the monitor call may change SI
        MOV     AH,0CH          ; AH = 0CH: WRCHAR
        INT     28H
        POP     SI
        INC     SI              ; next character
        JMP     NEXT_CHAR

PRINT_DONE:

        RET

; IR0_ISR / IR1_ISR: run when IR0 / IR1 comes.

IR0_ISR:

        PUSH    AX              ; keep the registers we use
        PUSH    DS
        MOV     AX,0080H
        MOV     DS,AX           ; DS may be different inside a monitor call
        MOV     BYTE PTR [WHICH_INT],1 ; IR0 came
        MOV     AL,20H          ; EOI: tell the 8259 we are done
        OUT     40H,AL
        POP     DS
        POP     AX
        IRET                    ; back to where the program was

IR1_ISR:

        PUSH    AX
        PUSH    DS
        MOV     AX,0080H
        MOV     DS,AX
        MOV     BYTE PTR [WHICH_INT],2 ; IR1 came
        MOV     AL,20H          ; EOI
        OUT     40H,AL
        POP     DS
        POP     AX
        IRET

; --- Data ---

WHICH_INT   DB      0           ; last interrupt: 0 none, 1 IR0, 2 IR1
SHOWN_INT   DB      0FFH        ; message on the display (FFH = nothing yet)
MSG_NO      DB      'NO INT',0
MSG_IR0     DB      'IR0 INT',0
MSG_IR1     DB      'IR1 INT',0
