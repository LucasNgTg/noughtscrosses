TITLE JOGO_VELHA
.MODEL SMALL
.STACK 100H

.DATA
  ; ==========================================
  ; CONFIGURAÇÕES DE VÍDEO E POSICIONAMENTO
  ; ==========================================

  VIDEO_SEG EQU 0B800H
  ADDR_TAB EQU 710

  H_CENTER EQU 12
  W_CENTER EQU 39

  ; ==========================================
  ; ATRIBUTOS DE CORES
  ; ==========================================

  ; Tabuleiro
  CLR_X EQU 0CH
  CLR_O EQU 09H
  CLR_CPU EQU 0AH
  CLR_LINES EQU 0FH
  CLR_PLACEHOLDERS EQU 08H
  CLR_DRAW EQU 0DH

  ; Interface
  CLR_WARNING EQU 04H
  CLR_HINT EQU 08H

  ; Menu
  CLR_MENU_TITLE EQU 06H
  CLR_MENU_SEL EQU 0BH
  CLR_MENU_INST EQU 08H
  CLR_MENU_OPT EQU 0FH

  ; Encerramento
  CLR_REPLAY EQU 0FH

  ; ==========================================
  ; ESTADO DO JOGO
  ; ==========================================

  GAME_MODE DB 1
  TURN_NOW DB 'X'
  MOVE_COUNT DB 0
  WINNER DB 0

  ; ==========================================
  ; ESTRUTURAS DE DADOS DO JOGO
  ; ==========================================

  MATRIX DB 9 DUP(0)

  ; Combinações vencedoras
  WIN_COMBOS DB 0,1,2, 3,4,5, 6,7,8
             DB 0,3,6, 1,4,7, 2,5,8
             DB 0,4,8, 2,4,6

  ; ==========================================
  ; ELEMENTOS GRÁFICOS DO TABULEIRO
  ; ==========================================

  HSEP DB '--+---+--'
  LEN_HSEP EQU 9

  ; ==========================================
  ; MENU PRINCIPAL
  ; ==========================================

  MSG_MENU DB '=== JOGO DA VELHA ==='
           DB '[1] Jogador vs Jogador'
           DB '[2] Jogador vs Computador'
           DB 'Digite [1] ou [2]:  '

  LEN_MENU_TITLE EQU 21
  LEN_MENU_SEL EQU 3
  LEN_MENU_OPT1 EQU 22
  LEN_MENU_OPT2 EQU 25
  LEN_MENU_INPUT EQU 20
  LINES_MENU_TITLE EQU 5

  MSG_MODE_ERROR DB 'Modo invalido.$'
  LEN_MODE_ERROR EQU 14

  ; ==========================================
  ; MENSAGENS DE JOGADA
  ; ==========================================

  MSG_TURN_X DB 'Jogador X$'
  MSG_TURN_O DB 'Jogador O$'
  MSG_TURN DB 'Digite o lance [1-9]: $'

  LEN_MSG_PID EQU 9
  LEN_MSG_TURN EQU 23

  MSG_INVALID DB 'Posicao invalida!$'
  LEN_INVALID EQU 17

  MSG_BUSY DB 'Essa casa ja esta ocupada!$'
  LEN_BUSY EQU 26

  ; ==========================================
  ; MENSAGENS DE ENCERRAMENTO
  ; ==========================================

  MSG_X_WINS DB 'Vitoria do jogador X!'
  MSG_O_WINS DB 'Vitoria do jogador O!'
  LEN_WIN EQU 21

  MSG_CPU_WINS DB 'Vitoria do computador!'
  LEN_CPU_WIN EQU 22

  MSG_DRAW DB 'Empate!'
  LEN_DRAW EQU 7

  MSG_REPLAY DB 'Jogar novamente? [S/N]:  '
  LEN_REPLAY EQU 25

  MSG_ANY_KEY DB 'Aperte qualquer tecla para continuar.'
  LEN_ANY_KEY EQU 37

.CODE

; ==========================================
; PROGRAMA PRINCIPAL
; ==========================================

MAIN PROC

  MOV AX, @DATA
  MOV DS, AX

MENU:
  MOV AX, 0003H
  INT 10H

  CALL PRINT_MENU

  MOV AH, 01H
  INT 21h

  CMP AL, '1'
  JE SET_PVP

  CMP AL, '2'
  JE SET_PVC

  MOV AH, 03H
  XOR BH, 00H
  INT 10H

  MOV AH, 02H
  ADD DH, 2
  MOV DL, LEN_MODE_ERROR
  CALL CENTER_TXT
  INT 10H

  LEA SI, MSG_MODE_ERROR
  MOV CX, LEN_MODE_ERROR
  MOV BL, CLR_WARNING
  CALL PRINT_STR

  CALL ANY_KEY

  JMP MENU

SET_PVP:
  MOV GAME_MODE, 1
  JMP START_MATCH

SET_PVC:
  MOV GAME_MODE, 2

START_MATCH:
  CALL RESET_BOARD

GAME_LOOP:
  CALL DRAW_BOARD

  CMP GAME_MODE, 2
  JNE HUMAN_TURN

  CMP TURN_NOW, 'O'
  JNE HUMAN_TURN

  CALL CPU_MOVE
  JMP CHECK_MOVE

HUMAN_TURN:
  CALL HUMAN_MOVE

CHECK_MOVE:
  CALL CHECK_WIN

  CMP WINNER, 0
  JNE GAME_OVER

  CMP MOVE_COUNT, 9
  JE GAME_OVER

  ; altera o símbolo entre X e O
  XOR TURN_NOW, 17H
  JMP GAME_LOOP

GAME_OVER:
  CALL DRAW_BOARD

  MOV AH, 03H
  INT 10H

  CMP WINNER, 'X'
  JE SHOW_X_WIN

  CMP WINNER, 'O'
  JE SHOW_O_WIN

  LEA SI, MSG_DRAW
  MOV BL, CLR_DRAW
  MOV CX, LEN_DRAW
  MOV DL, LEN_DRAW
  JMP PRINT_RESULT

SHOW_X_WIN:
  LEA SI, MSG_X_WINS
  MOV BL, CLR_X
  MOV CX, LEN_WIN
  MOV DL, LEN_WIN
  JMP PRINT_RESULT

SHOW_O_WIN:
  CMP GAME_MODE, 2
  JE SHOW_CPU_WIN

  LEA SI, MSG_O_WINS
  MOV BL, CLR_O
  MOV CX, LEN_WIN
  MOV DL, LEN_WIN
  JMP PRINT_RESULT

SHOW_CPU_WIN:
  LEA SI, MSG_CPU_WINS
  MOV BL, CLR_CPU
  MOV CX, LEN_CPU_WIN
  MOV DL, LEN_CPU_WIN

PRINT_RESULT:
  MOV AH, 02H
  ADD DH, 2
  CALL CENTER_TXT
  INT 10H

  CALL PRINT_STR

  MOV AH, 02H
  ADD DH, 2
  MOV DL, LEN_REPLAY
  CALL CENTER_TXT
  INT 10H

  MOV CX, LEN_REPLAY
  LEA SI, MSG_REPLAY
  MOV BL, CLR_REPLAY
  CALL PRINT_STR

  ADD DL, LEN_REPLAY
  DEC DL
  INT 10H

  MOV AH, 01H
  INT 21H

  OR AL, 20H
  CMP AL, 's'
  JE REINICIAR_JOGO

  JMP ENCERRAR_JOGO

REINICIAR_JOGO:
  JMP MENU

ENCERRAR_JOGO:
  MOV AX, 4C00H
  INT 21H

MAIN ENDP


; ==========================================
; REINICIALIZA O TABULEIRO
; ==========================================

RESET_BOARD PROC NEAR

  PUSH AX
  PUSH CX
  PUSH SI
  PUSH DI

  PUSH DS
  POP ES

  CLD

  LEA SI, MATRIX
  MOV DI, SI
  MOV CX, 9

  XOR AL, AL
  REP STOSB

  MOV TURN_NOW, 'X'
  MOV MOVE_COUNT, 0
  MOV WINNER, 0

  POP DI
  POP SI
  POP CX
  POP AX

  RET

RESET_BOARD ENDP


; ==========================================
; JOGADA DO JOGADOR HUMANO
; ==========================================

HUMAN_MOVE PROC NEAR

  PUSH AX
  PUSH BX
  PUSH CX
  PUSH DX
  PUSH SI

  XOR BH, BH
ASK_MOVE:
  CALL DRAW_BOARD
  ; verifica de quem é a vez
  CMP TURN_NOW, 'X'
  JE ASK_X

  ; inicializa os argumentos
  ; para o jogador O
  LEA SI, MSG_TURN_O ; 
  MOV BL, CLR_O
  JMP PRINT_PROMPT

ASK_X:
  ; inicializa os argumentos
  ; para o jogador X
  LEA SI, MSG_TURN_X
  MOV BL, CLR_X

PRINT_PROMPT:
  ; obtém a posição atual do cursor
  MOV AH, 03H
  INT 10H

  ; imprime a identificação
  ; do jogador centralizada
  ; na tela
  MOV AH, 02H
  ADD DH, 2
  MOV DL, LEN_MSG_PID
  CALL CENTER_TXT
  INT 10H

  MOV CX, LEN_MSG_PID
  CALL PRINT_STR

  ; imprime a mensagem
  ; do lance centralizada
  ; na tela
  MOV AH, 02H
  INC DH
  MOV DL, LEN_MSG_TURN
  CALL CENTER_TXT
  INT 10H

  LEA DX, MSG_TURN
  MOV AH, 09H
  INT 21H

  ; lê o caractere
  ; digitado pelo jogador
  MOV AH, 01H
  INT 21H

  ; testa entrada de 1 a 9
  CMP AL, '1'
  JB INVALID_MOVE

  CMP AL, '9'
  JA INVALID_MOVE

  ; converte ASCII em indice de 0 a 8
  SUB AL, '1'
  XOR AH, AH
  LEA SI, MATRIX
  ADD SI, AX

  ; verifica se a casa esta livre
  CMP BYTE PTR MATRIX[SI], 0
  JNE OCCUPIED

  ; grava X ou O
  MOV AL, TURN_NOW
  MOV MATRIX[SI], AL

  INC MOVE_COUNT

  JMP MOVE_OK

INVALID_MOVE:
  MOV AH, 03H
  INT 10H

  MOV AH, 02H
  ADD DH, 2
  MOV DL, LEN_INVALID
  CALL CENTER_TXT
  INT 10H

  LEA SI, MSG_INVALID
  MOV CX, LEN_INVALID
  
  MOV BL, CLR_WARNING
  CALL PRINT_STR

  JMP MOVE_WARNING

OCCUPIED:
  MOV AH, 03H
  INT 10H

  MOV AH, 02H
  ADD DH, 2
  MOV DL, LEN_BUSY
  CALL CENTER_TXT
  INT 10H

  LEA SI, MSG_BUSY
  MOV CX, LEN_BUSY
  MOV BL, CLR_WARNING
  CALL PRINT_STR

MOVE_WARNING:
  CALL ANY_KEY
  JMP ASK_MOVE

MOVE_OK:
  POP SI
  POP DX
  POP CX
  POP BX
  POP AX

  RET

HUMAN_MOVE ENDP


; ==========================================
; VERIFICA SE EXISTE VENCEDOR
; ==========================================

CHECK_WIN PROC NEAR

  PUSH AX
  PUSH BX
  PUSH CX
  PUSH SI
  PUSH DI

  LEA SI, WIN_COMBOS
  MOV CX, 8

CHECK_LINE:
  ; Primeira casa

  MOV BL, [SI]
  XOR BH, BH

  MOV DI, BX
  MOV AL, MATRIX[DI]

  CMP AL, 0
  JE NEXT_LINE

  ; Segunda casa

  MOV BL, [SI+1]
  XOR BH, BH

  MOV DI, BX

  CMP AL, MATRIX[DI]
  JNE NEXT_LINE

  ; Terceira casa

  MOV BL, [SI+2]
  XOR BH, BH

  MOV DI, BX

  CMP AL, MATRIX[DI]
  JNE NEXT_LINE

  ; Encontrou tres marcas iguais

  MOV WINNER, AL
  JMP END_CHECK

NEXT_LINE:
  ADD SI, 3
  LOOP CHECK_LINE

END_CHECK:
  POP DI
  POP SI
  POP CX
  POP BX
  POP AX

  RET

CHECK_WIN ENDP


; ==========================================
; BUSCA JOGADA TATICA DA CPU
; ==========================================

FIND_TACTIC PROC NEAR

  PUSH BX
  PUSH CX
  PUSH DX
  PUSH SI
  PUSH DI

  ; AL = marca que queremos analisar

  MOV DL, AL

  LEA SI, WIN_COMBOS
  MOV CX, 8

TACTIC_LINE:
  XOR DH, DH

  ; Indice da casa vazia
  MOV AH, 0FFH

  PUSH CX
  MOV CX, 3

TACTIC_CELL:
  MOV BL, [SI]
  XOR BH, BH

  MOV DI, BX
  MOV BL, MATRIX[DI]

  CMP BL, DL
  JE TACTIC_MATCH

  CMP BL, 0
  JE TACTIC_EMPTY

  ; Existe marca adversaria
  OR DH, 80H

  JMP TACTIC_ADVANCE

TACTIC_MATCH:
  INC DH
  JMP TACTIC_ADVANCE

TACTIC_EMPTY:
  MOV AH, [SI]

TACTIC_ADVANCE:
  INC SI

  LOOP TACTIC_CELL

  POP CX

  CMP DH, 2
  JNE TACTIC_NEXT

  CMP AH, 0FFH
  JE TACTIC_NEXT

  ; Retorna indice livre em AL
  MOV AL, AH

  JMP TACTIC_DONE

TACTIC_NEXT:
  LOOP TACTIC_LINE

  MOV AL, 0FFH

TACTIC_DONE:
  POP DI
  POP SI
  POP DX
  POP CX
  POP BX

  RET

FIND_TACTIC ENDP


; ==========================================
; JOGADA AUTOMATICA DO COMPUTADOR
; ==========================================

CPU_MOVE PROC NEAR

  PUSH AX
  PUSH SI

  ; Tenta completar uma linha de O

  MOV AL, 'O'
  CALL FIND_TACTIC

  CMP AL, 0FFH
  JNE CPU_PLACE

  ; Tenta impedir a vitoria de X

  MOV AL, 'X'
  CALL FIND_TACTIC

  CMP AL, 0FFH
  JNE CPU_PLACE

  ; Se possivel, ocupa o centro

  CMP BYTE PTR MATRIX[4], 0
  JNE CPU_FIND_FREE

  MOV AL, 4
  JMP CPU_PLACE

CPU_FIND_FREE:
  XOR SI, SI

CPU_SEARCH:
  CMP SI, 9
  JAE CPU_DONE

  CMP BYTE PTR MATRIX[SI], 0
  JE CPU_FOUND

  INC SI
  JMP CPU_SEARCH

CPU_FOUND:
  MOV AX, SI

CPU_PLACE:
  XOR AH, AH
  MOV SI, AX

  MOV BYTE PTR MATRIX[SI], 'O'

  INC MOVE_COUNT

CPU_DONE:
  POP SI
  POP AX

  RET

CPU_MOVE ENDP

; ==========================================
; IMPRESSÃO DO MENU
; ==========================================

PRINT_MENU PROC NEAR
  PUSH AX
  PUSH BX
  PUSH CX
  PUSH DX
  PUSH DS
  PUSH SI

  MOV AH, 02H ; função de mover cursor
  XOR BH, BH ; página 0

  ; centraliza o menu verticalmente
  MOV DH, LINES_MENU_TITLE
  SHR DH, 1
  NEG DH
  ADD DH, H_CENTER

  ; centraliza o menu horizontalmente
  MOV DL, LEN_MENU_TITLE
  CALL CENTER_TXT

  INT 10H

  ; imprime o título
  MOV CX, LEN_MENU_TITLE
  MOV BL, CLR_MENU_TITLE
  LEA SI, MSG_MENU
  CALL PRINT_STR

  ; posiciona o cursor na próxima linha
  MOV DL, LEN_MENU_OPT2
  CALL CENTER_TXT
  INC DH
  INT 10H

  ; imprime o índice da opção 1
  MOV CX, LEN_MENU_SEL
  MOV BL, CLR_MENU_SEL
  ADD SI, LEN_MENU_TITLE
  CALL PRINT_STR

  ; avança o cursor para depois do índice
  PUSH DX
  ADD DL, LEN_MENU_SEL
  INT 10H
  POP DX

  ; imprime a opção 1
  NEG CX
  ADD CX, LEN_MENU_OPT1
  MOV BL, CLR_MENU_OPT
  ADD SI, LEN_MENU_SEL
  CALL PRINT_STR

  ; posiciona o cursor na próxima linha
  INC DH
  INT 10H

  ; imprime o índice da opção 2
  ADD SI, CX
  MOV CX, LEN_MENU_SEL
  MOV BL, CLR_MENU_SEL
  CALL PRINT_STR

  ; avança o cursor para depois do índice
  PUSH DX
  ADD DL, LEN_MENU_SEL
  INT 10H
  POP DX

  ; imprime a opção 2
  NEG CX
  ADD CX, LEN_MENU_OPT2
  MOV BL, CLR_MENU_OPT
  ADD SI, LEN_MENU_SEL
  CALL PRINT_STR

  ; posiciona o cursor na próxima linha
  ADD DH, 2
  MOV DL, LEN_MENU_INPUT
  CALL CENTER_TXT
  INT 10H

  ; imprime a instrução para o usuário
  ADD SI, CX
  MOV CX, LEN_MENU_INPUT
  MOV BL, CLR_MENU_INST
  CALL PRINT_STR

  ; posiciona o cursor depois da instrução
  ADD DL, LEN_MENU_INPUT
  DEC DL
  INT 10H

  POP SI
  POP DS
  POP DX
  POP CX
  POP BX
  POP AX
  RET
PRINT_MENU ENDP

; ==========================================
; FUNÇÃO AUXILIAR: CENTRALIZA O TEXTO QUE SERÁ IMPRESSO
; ==========================================

CENTER_TXT PROC NEAR
  SHR DL, 1
  NEG DL
  ADD DL, W_CENTER

  RET
CENTER_TXT ENDP

; ==========================================
; FUNÇÃO AUXILIAR: IMPRIME STRING COM ATRIBUTO
; ==========================================

PRINT_STR PROC NEAR
  ; ENTRADAS:
  ; BH = PÁGINA
  ; DS:SI = INÍCIO DA STRING
  ; BL = ATRIBUTO
  ; CX = TAMANHO DA STRING

  PUSH DS
  PUSH SI
  PUSH CX
  PUSH AX

  MOV AH, 09H

  STD
  ADD SI, CX
  DEC SI

PRINT_MENU_TITLE:
  LODSB
  INT 10H
  LOOP PRINT_MENU_TITLE

  POP AX
  POP CX
  POP SI
  POP DS

  RET
PRINT_STR ENDP

; ==========================================
; MENSAGEM "APERTE QUALQUER TECLA"
; ==========================================

ANY_KEY PROC NEAR
  PUSH AX
  PUSH BX
  PUSH CX
  PUSH DX
  PUSH DI

  MOV AH, 01H
  MOV CH, 20H
  INT 10H

  MOV AH, 02H
  ADD DH, 1
  MOV DL, LEN_ANY_KEY
  CALL CENTER_TXT
  INT 10H

  LEA SI, MSG_ANY_KEY
  MOV CX, LEN_ANY_KEY
  MOV BL, CLR_HINT
  CALL PRINT_STR

  MOV AH, 01H
  INT 21H

  MOV AH, 01H
  MOV CH, 06H
  INT 10H

  POP DI
  POP DX
  POP CX
  POP BX
  POP AX

  RET
ANY_KEY ENDP

; ==========================================
; DESENHO DO TABULEIRO
; ==========================================

DRAW_BOARD PROC NEAR

  PUSH AX
  PUSH DX
  PUSH CX
  PUSH SI
  PUSH DI
  PUSH ES

  CLD

  ; Limpa tela e seleciona modo texto

  MOV AX, 0003H
  INT 10H

  ; Segmento da memoria de video

  MOV AX, VIDEO_SEG
  MOV ES, AX

  LEA SI, MATRIX

  MOV DI, ADDR_TAB

  ; Contador ASCII das casas
  MOV AL, '1'

  ; Tres linhas
  MOV CX, 3

LIN:
  PUSH CX

  ; Tres colunas
  MOV CX, 3

  PUSH DI

COL:
  MOV AH, CLR_PLACEHOLDERS
  PUSH AX

  MOV AL, DS:[SI]

  CMP AL, 0
  JE PRINT_POS

  CMP AL, 'X'
  JE PRINT_X

  ; Impressao do O

  MOV AH, CLR_O
  MOV ES:[DI], AX

  POP AX

  JMP CONTINUE_PRINT_TAB

PRINT_X:
  MOV AH, CLR_X
  MOV ES:[DI], AX

  POP AX

  JMP CONTINUE_PRINT_TAB

PRINT_POS:
  POP AX
  MOV ES:[DI], AX

CONTINUE_PRINT_TAB:
  CMP CX, 1
  JE SKIP_PRINT_VSEP

PRINT_VSEP:
  ADD DI, 4

  PUSH AX

  MOV AL, '|'
  MOV AH, CLR_LINES

  MOV ES:[DI], AX

  POP AX

  ADD DI, 4

SKIP_PRINT_VSEP:
  INC AL
  INC SI

  LOOP COL

  ; Proxima linha

  POP DI
  ADD DI, 160

  CMP AL, '9'
  JA SKIP_PRINT_HSEP

  PUSH DI
  PUSH AX
  PUSH SI

  MOV AH, CLR_LINES

  LEA SI, HSEP
  MOV CX, LEN_HSEP

PRINT_HSEP:
  LODSB

  MOV ES:[DI], AX

  ADD DI, 2
  LOOP PRINT_HSEP

  POP SI
  POP AX
  POP DI

  ADD DI, 160

SKIP_PRINT_HSEP:
  POP CX

  LOOP LIN

  ; Posiciona cursor abaixo do tabuleiro

  MOV AH, 02H
  MOV BH, 00H
  MOV DX, 0A00H

  INT 10H

  POP ES
  POP DI
  POP SI
  POP CX
  POP DX
  POP AX

  RET

DRAW_BOARD ENDP

END MAIN
