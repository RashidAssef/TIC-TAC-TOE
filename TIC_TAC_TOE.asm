.MODEL SMALL

.STACK 100H

.DATA
; declare variables here

; BOARD ARRAY: 9 CELLS, STARTS WITH DIGITS 1 TO 9
BOARD DB '1','2','3','4','5','6','7','8','9'

; WIN_LINES TABLE: 8 WINNING LINES, 3 CELL INDEXES EACH
WIN_LINES DB 0,1,2      ; ROW 1
          DB 3,4,5      ; ROW 2
          DB 6,7,8      ; ROW 3
          DB 0,3,6      ; COLUMN 1
          DB 1,4,7      ; COLUMN 2
          DB 2,5,8      ; COLUMN 3
          DB 0,4,8      ; DIAGONAL 1
          DB 2,4,6      ; DIAGONAL 2

PLAYER DB 1             ; CURRENT PLAYER (1 OR 2)
MARK   DB 'X'           ; CURRENT PLAYER'S MARK (X OR O)
MOVES  DB 0             ; NUMBER OF VALID MOVES SO FAR

; TIMER VARIABLES
TIME_LEFT DB 10         ; SECONDS LEFT FOR THIS MOVE
LAST_SEC  DB 0          ; LAST CLOCK SECOND WE SAW

; SETTINGS VARIABLES (CHANGED FROM THE SETTINGS MENU)
BOARD_COLOR DB 1        ; 0 TO 6  (1 = BLUE)
FONT_COLOR  DB 15       ; 9 TO 15 (15 = WHITE)
P1_MARK     DB 'X'
P2_MARK     DB 'O'
P1_NAME     DB "Player 1$  "    ; 10 LETTERS + '$' = 11 BYTES
P2_NAME     DB "Player 2$  "    ; 10 LETTERS + '$' = 11 BYTES

; MESSAGE TO SHOW UNDER THE BOARD (HOLDS THE ADDRESS OF A STRING)
MSG DW ?

HEAD_MSG     DB "===== TIC-TAC-TOE =====",10,13,"$"
VS_MSG       DB "  vs  $"
MENU_MSG     DB 10,13,10,13,"[1] Play   [2] Settings   [3] Exit",10,13
             DB "Enter your choice: $"

ASK_MSG      DB ", enter a cell (1-9)",10,13,"$"
TIME_MSG     DB 13,"Time left: $"
TEN_MSG      DB "10$"
CELL_MSG     DB " sec   Your move: $"

EMPTY_MSG    DB "$"
INVALID_MSG  DB "Invalid input! Enter a number from 1 to 9.$"
OCCUPIED_MSG DB "That cell is already taken! Choose another.$"
TIMEUP_MSG   DB "Time is up! The turn goes to the other player.$"
WIN_MSG      DB " wins!$"
DRAW_MSG     DB "The game is a draw!$"
BACK_MSG     DB 10,13,"Press 0 to go back to the menu: $"

SET_MSG      DB 10,13,"----- SETTINGS -----",10,13
             DB "1. Board color",10,13
             DB "2. Font color",10,13
             DB "3. Player 1 symbol (X or O)",10,13
             DB "4. Player 1 name",10,13
             DB "5. Player 2 name",10,13
             DB "0. Back to menu",10,13
             DB "Enter your choice: $"
BOARD_C_MSG  DB 10,13,"0.Black 1.Blue 2.Green 3.Cyan 4.Red 5.Magenta 6.Brown",10,13
             DB "Board color: $"
FONT_C_MSG   DB 10,13,"1.Blue 2.Green 3.Cyan 4.Red 5.Magenta 6.Yellow 7.White",10,13
             DB "Font color: $"
SYMBOL_MSG   DB 10,13,"1.X 2.O",10,13
             DB "Player 1 symbol: $"
NAME_MSG     DB 10,13,"Type the name (max 10 letters) and press Enter: $"

ROW_LINE     DB "---+---+---$"
NEWL         DB 10,13,"$"

.CODE
MAIN PROC

; initialize DS

MOV AX,@DATA
MOV DS,AX

; enter your code here

;============
; 2.1 MAIN MENU
;============
MENU:
    ; GET READY FOR A NEW GAME: PUT '1' TO '9' BACK IN THE BOARD
    MOV SI, 0
    MOV CX, 9
    MOV AL, '1'
RESET_CELL:
    MOV BOARD[SI], AL
    INC SI
    INC AL
LOOP RESET_CELL

    CALL SHOW_HEADER
    LEA DX, MENU_MSG
    MOV AH, 9
    INT 21H

    MOV AH, 1
    INT 21H                 ; -> AL (ASCII CHARACTER)

    CMP AL, '1'
    JE MENU_PLAY
    CMP AL, '2'
    JE MENU_SETTINGS
    CMP AL, '3'
    JE EXIT
    JMP MENU                ; WRONG KEY -> SHOW THE MENU AGAIN

MENU_PLAY:
    CALL PLAY_GAME
    JMP MENU

MENU_SETTINGS:
    CALL SETTINGS
    JMP MENU

;exit to DOS
EXIT:
MOV AX,4C00H
INT 21H

MAIN ENDP

;============
; PLAY_GAME: PLAYS ONE FULL GAME
;============
PLAY_GAME PROC
    MOV MOVES, 0
    MOV PLAYER, 1           ; PLAYER 1 ALWAYS STARTS
    MOV AL, P1_MARK
    MOV MARK, AL
    LEA DX, EMPTY_MSG
    MOV MSG, DX             ; NO MESSAGE YET

;============
; 3.1 START THE 10 SECOND TIMER (ONCE PER TURN)
;============
NEW_TURN:
    MOV TIME_LEFT, 10
    MOV AH, 2CH
    INT 21H                 ; GET CLOCK TIME -> DH = SECONDS
    MOV LAST_SEC, DH

;============
; 1.1 DISPLAY BOARD (AFTER EVERY MOVE)
;============
GAME_LOOP:
    CALL SHOW_HEADER
    CALL PRINT_BOARD

    LEA DX, NEWL
    MOV AH, 9
    INT 21H
    MOV DX, MSG             ; ERROR / TIME UP MESSAGE (OR EMPTY)
    MOV AH, 9
    INT 21H

;============
; 1.2 SHOW WHOSE TURN IT IS
;============
    LEA DX, NEWL
    MOV AH, 9
    INT 21H

    CMP PLAYER, 1
    JE SHOW_P1
    LEA DX, P2_NAME         ; ELSE: PLAYER 2
    JMP SHOW_PROMPT
SHOW_P1:
    LEA DX, P1_NAME         ; IF: PLAYER 1
SHOW_PROMPT:
    MOV BL, MARK
    CALL SHOW_PLAYER        ; NAME (MARK)
    LEA DX, ASK_MSG
    MOV AH, 9
    INT 21H

;============
; 3.2 SHOW THE TIME LEFT (SAME LINE EVERY TIME)
;============
SHOW_TIME:
    LEA DX, TIME_MSG        ; STARTS WITH 13 -> GO TO START OF LINE
    MOV AH, 9
    INT 21H

    CMP TIME_LEFT, 10
    JE SHOW_TEN
    MOV DL, ' '             ; ELSE: ONE DIGIT (0 TO 9)
    MOV AH, 2
    INT 21H
    MOV DL, TIME_LEFT
    ADD DL, 30H
    MOV AH, 2
    INT 21H
    JMP SHOW_CELL_MSG
SHOW_TEN:
    LEA DX, TEN_MSG         ; IF: 10 HAS TWO DIGITS
    MOV AH, 9
    INT 21H
SHOW_CELL_MSG:
    LEA DX, CELL_MSG
    MOV AH, 9
    INT 21H

;============
; 3.3 WAIT FOR A KEY AND COUNT THE SECONDS
;============
WAIT_KEY:
    MOV AH, 0BH
    INT 21H                 ; IS A KEY PRESSED? AL = 0 MEANS NO
    CMP AL, 0
    JNE READ_KEY            ; YES -> GO AND READ IT

    MOV AH, 2CH
    INT 21H                 ; GET CLOCK TIME -> DH = SECONDS
    CMP DH, LAST_SEC
    JE WAIT_KEY             ; STILL THE SAME SECOND

    MOV LAST_SEC, DH        ; ONE SECOND PASSED
    CMP TIME_LEFT, 0
    JE TIME_UP
    DEC TIME_LEFT
    JMP SHOW_TIME

;============
; 1.3 ACCEPT PLAYER MOVE
;============
READ_KEY:
    MOV AH, 1
    INT 21H                 ; -> AL (ASCII CHARACTER)

    CMP AL, '1'
    JL INVALID              ; LESS THAN '1'
    CMP AL, '9'
    JG INVALID              ; GREATER THAN '9'

    SUB AL, 30H             ; '1'..'9' -> 1..9
    SUB AL, 1               ; 1..9 -> 0..8 (ARRAY INDEX)
    MOV AH, 0
    MOV SI, AX              ; SI = INDEX OF CHOSEN CELL

;============
; 1.4 PREVENT OCCUPIED POSITIONS
;============
    CMP BOARD[SI], 'X'
    JE OCCUPIED
    CMP BOARD[SI], 'O'
    JE OCCUPIED
    JMP PLACE_MARK          ; CELL IS FREE

INVALID:
    LEA DX, INVALID_MSG
    MOV MSG, DX
    JMP GAME_LOOP           ; SAME PLAYER TRIES AGAIN, SAME TIMER

OCCUPIED:
    LEA DX, OCCUPIED_MSG
    MOV MSG, DX
    JMP GAME_LOOP           ; SAME PLAYER TRIES AGAIN, SAME TIMER

TIME_UP:
    LEA DX, TIMEUP_MSG
    MOV MSG, DX
    JMP SWITCH_PLAYER       ; NO MARK PLACED, TURN IS LOST

PLACE_MARK:
    MOV AL, MARK
    MOV BOARD[SI], AL       ; PUT X OR O IN THE CELL
    INC MOVES               ; 1.6 COUNT THE VALID MOVE
    LEA DX, EMPTY_MSG
    MOV MSG, DX             ; REMOVE THE OLD MESSAGE

;============
; 1.5 DETECT WINNER
;============
    MOV SI, 0               ; SI WALKS THROUGH WIN_LINES
    MOV CX, 8               ; 8 LINES TO CHECK
    MOV BH, 0               ; BX WILL HOLD A CELL INDEX
    MOV AL, MARK            ; AL = CURRENT PLAYER'S MARK

CHECK_LINE:
    MOV BL, WIN_LINES[SI]   ; FIRST CELL OF THE LINE
    CMP BOARD[BX], AL
    JNE NEXT_LINE

    MOV BL, WIN_LINES[SI+1] ; SECOND CELL OF THE LINE
    CMP BOARD[BX], AL
    JNE NEXT_LINE

    MOV BL, WIN_LINES[SI+2] ; THIRD CELL OF THE LINE
    CMP BOARD[BX], AL
    JE WINNER               ; ALL 3 MATCH

NEXT_LINE:
    ADD SI, 3               ; GO TO NEXT LINE (3 BYTES)
LOOP CHECK_LINE

;============
; 1.6 DETECT DRAW (ONLY AFTER NO WINNER)
;============
    CMP MOVES, 9
    JE DRAW

;============
; 1.2 SWITCH PLAYER (IF-ELSE)
;============
SWITCH_PLAYER:
    CMP PLAYER, 1
    JE MAKE_P2
    MOV PLAYER, 1           ; ELSE: 2 -> 1
    MOV AL, P1_MARK
    MOV MARK, AL
    JMP NEW_TURN
MAKE_P2:
    MOV PLAYER, 2           ; IF: 1 -> 2
    MOV AL, P2_MARK
    MOV MARK, AL
    JMP NEW_TURN

; WINNER BLOCK
WINNER:
    CALL SHOW_HEADER
    CALL PRINT_BOARD
    LEA DX, NEWL
    MOV AH, 9
    INT 21H

    CMP PLAYER, 1
    JE SHOW_WIN1
    LEA DX, P2_NAME
    JMP SHOW_WIN
SHOW_WIN1:
    LEA DX, P1_NAME
SHOW_WIN:
    MOV BL, MARK
    CALL SHOW_PLAYER        ; NAME (MARK)
    LEA DX, WIN_MSG
    MOV AH, 9
    INT 21H
    JMP GAME_END

; DRAW BLOCK
DRAW:
    CALL SHOW_HEADER
    CALL PRINT_BOARD
    LEA DX, NEWL
    MOV AH, 9
    INT 21H
    LEA DX, DRAW_MSG
    MOV AH, 9
    INT 21H

; WAIT FOR '0', THEN GO BACK TO THE MENU
GAME_END:
    LEA DX, BACK_MSG
    MOV AH, 9
    INT 21H
WAIT_ZERO:
    MOV AH, 1
    INT 21H
    CMP AL, '0'
    JNE WAIT_ZERO

    RET
PLAY_GAME ENDP

;============
; 4. SETTINGS: CHANGE COLORS, SYMBOL AND NAMES
;============
SETTINGS PROC
SETTINGS_MENU:
    CALL SHOW_HEADER        ; SHOWS THE CURRENT NAMES AND SYMBOLS
    CALL PRINT_BOARD        ; SHOWS THE CURRENT COLORS
    LEA DX, SET_MSG
    MOV AH, 9
    INT 21H

    MOV AH, 1
    INT 21H

    CMP AL, '1'
    JE SET_BOARD
    CMP AL, '2'
    JE SET_FONT
    CMP AL, '3'
    JE SET_SYMBOL
    CMP AL, '4'
    JE SET_NAME1
    CMP AL, '5'
    JE SET_NAME2
    CMP AL, '0'
    JE SET_BACK
    JMP SETTINGS_MENU       ; WRONG KEY -> SHOW SETTINGS AGAIN

SET_BACK:
    RET

; 4(d) NAMES
SET_NAME1:
    LEA BX, P1_NAME         ; BX = ARRAY TO FILL
    CALL READ_NAME
    JMP SETTINGS_MENU
SET_NAME2:
    LEA BX, P2_NAME
    CALL READ_NAME
    JMP SETTINGS_MENU

; 4(a) BOARD COLOR
SET_BOARD:
    LEA DX, BOARD_C_MSG
    MOV AH, 9
    INT 21H
    MOV AH, 1
    INT 21H
    CMP AL, '0'
    JL SETTINGS_MENU        ; WRONG KEY -> NOTHING CHANGES
    CMP AL, '6'
    JG SETTINGS_MENU
    SUB AL, 30H             ; '0'..'6' -> 0..6 (COLOR NUMBER)
    MOV BOARD_COLOR, AL
    JMP SETTINGS_MENU

; 4(b) FONT COLOR
SET_FONT:
    LEA DX, FONT_C_MSG
    MOV AH, 9
    INT 21H
    MOV AH, 1
    INT 21H
    CMP AL, '1'
    JL SETTINGS_MENU        ; WRONG KEY -> NOTHING CHANGES
    CMP AL, '7'
    JG SETTINGS_MENU
    SUB AL, 30H             ; '1'..'7' -> 1..7
    ADD AL, 8               ; 1..7 -> 9..15 (BRIGHT COLORS)
    MOV FONT_COLOR, AL
    JMP SETTINGS_MENU

; 4(c) SYMBOL OF PLAYER 1 (PLAYER 2 GETS THE OTHER ONE)
SET_SYMBOL:
    LEA DX, SYMBOL_MSG
    MOV AH, 9
    INT 21H
    MOV AH, 1
    INT 21H
    CMP AL, '1'
    JE P1_GETS_X
    CMP AL, '2'
    JE P1_GETS_O
    JMP SETTINGS_MENU       ; WRONG KEY -> NOTHING CHANGES
P1_GETS_X:
    MOV P1_MARK, 'X'
    MOV P2_MARK, 'O'
    JMP SETTINGS_MENU
P1_GETS_O:
    MOV P1_MARK, 'O'
    MOV P2_MARK, 'X'
    JMP SETTINGS_MENU
SETTINGS ENDP

;============
; READ_NAME: READS A NAME INTO THE ARRAY AT BX
;============
READ_NAME PROC
    LEA DX, NAME_MSG
    MOV AH, 9
    INT 21H
    MOV SI, 0               ; SI = NUMBER OF LETTERS SO FAR

NEXT_LETTER:
    MOV AH, 1
    INT 21H
    CMP AL, 13              ; 13 = ENTER KEY
    JE NAME_DONE
    CMP AL, 8               ; 8 = BACKSPACE KEY
    JE ERASE_LETTER
    CMP SI, 10
    JE NEXT_LETTER          ; ALREADY 10 LETTERS -> IGNORE THE REST
    MOV [BX+SI], AL         ; STORE THE LETTER
    INC SI
    JMP NEXT_LETTER

ERASE_LETTER:
    CMP SI, 0
    JE NEXT_LETTER          ; NOTHING TO ERASE
    DEC SI                  ; NEXT LETTER REPLACES THE LAST ONE
    JMP NEXT_LETTER

NAME_DONE:
    CMP SI, 0
    JE NAME_END             ; NOTHING TYPED -> KEEP THE OLD NAME
    MOV BYTE PTR [BX+SI], '$'   ; END OF THE STRING
NAME_END:
    RET
READ_NAME ENDP

;============
; SHOW_PLAYER: PRINTS NAME (MARK)
; DX = ADDRESS OF THE NAME, BL = MARK
;============
SHOW_PLAYER PROC
    MOV AH, 9
    INT 21H                 ; PRINT THE NAME
    MOV DL, ' '
    MOV AH, 2
    INT 21H
    MOV DL, '('
    MOV AH, 2
    INT 21H
    MOV DL, BL              ; PRINT THE MARK
    MOV AH, 2
    INT 21H
    MOV DL, ')'
    MOV AH, 2
    INT 21H
    RET
SHOW_PLAYER ENDP

;============
; SHOW_HEADER: CLEARS THE SCREEN, PRINTS TITLE AND PLAYERS
;============
SHOW_HEADER PROC
    ; CLEAR THE WHOLE SCREEN (BLACK, WITH THE CHOSEN FONT COLOR)
    MOV AH, 6
    MOV AL, 0               ; 0 = CLEAR
    MOV BH, FONT_COLOR
    MOV CH, 0               ; FROM ROW 0
    MOV CL, 0               ; FROM COLUMN 0
    MOV DH, 24              ; TO ROW 24
    MOV DL, 79              ; TO COLUMN 79
    INT 10H

    ; PUT THE CURSOR AT THE TOP LEFT CORNER
    MOV AH, 2
    MOV BH, 0
    MOV DH, 0               ; ROW 0
    MOV DL, 0               ; COLUMN 0
    INT 10H

    ; GAME TITLE
    LEA DX, HEAD_MSG
    MOV AH, 9
    INT 21H

    ; PLAYER 1 vs PLAYER 2
    LEA DX, P1_NAME
    MOV BL, P1_MARK
    CALL SHOW_PLAYER
    LEA DX, VS_MSG
    MOV AH, 9
    INT 21H
    LEA DX, P2_NAME
    MOV BL, P2_MARK
    CALL SHOW_PLAYER
    LEA DX, NEWL
    MOV AH, 9
    INT 21H
    RET
SHOW_HEADER ENDP

;============
; PRINT_BOARD: PRINTS THE 3x3 GRID
;============
PRINT_BOARD PROC
    ; COLOR THE BOARD AREA. COLOR BYTE = BOARD COLOR x 16 + FONT COLOR
    MOV AL, BOARD_COLOR
    ADD AL, AL              ; x 2
    ADD AL, AL              ; x 4
    ADD AL, AL              ; x 8
    ADD AL, AL              ; x 16
    ADD AL, FONT_COLOR
    MOV BH, AL
    MOV AH, 6
    MOV AL, 0
    MOV CH, 3               ; FROM ROW 3
    MOV CL, 0               ; FROM COLUMN 0
    MOV DH, 7               ; TO ROW 7  (5 ROWS)
    MOV DL, 10              ; TO COLUMN 10 (11 COLUMNS)
    INT 10H

    LEA DX, NEWL
    MOV AH, 9
    INT 21H

    MOV SI, 0               ; INDEX OF CELL
    MOV CX, 9               ; 9 CELLS
    MOV BL, 0               ; CELLS PRINTED IN CURRENT ROW

PRINT_CELL:
    MOV DL, ' '
    MOV AH, 2
    INT 21H
    MOV DL, BOARD[SI]       ; PRINT THE CELL
    MOV AH, 2
    INT 21H
    MOV DL, ' '
    MOV AH, 2
    INT 21H

    INC SI
    INC BL
    CMP BL, 3
    JE ROW_END              ; 3 CELLS DONE -> END OF ROW

    MOV DL, '|'             ; SEPARATOR BETWEEN CELLS
    MOV AH, 2
    INT 21H
    JMP NEXT_CELL

ROW_END:
    LEA DX, NEWL
    MOV AH, 9
    INT 21H
    MOV BL, 0               ; NEW ROW STARTS
    CMP SI, 9
    JE NEXT_CELL            ; NO LINE AFTER LAST ROW
    LEA DX, ROW_LINE        ; SEPARATOR BETWEEN ROWS
    MOV AH, 9
    INT 21H
    LEA DX, NEWL
    MOV AH, 9
    INT 21H

NEXT_CELL:
LOOP PRINT_CELL

    RET
PRINT_BOARD ENDP

    END MAIN
