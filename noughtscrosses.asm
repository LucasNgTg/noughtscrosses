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

  ; Modo de jogo (1 = PvP, 2 = PvC)
  GAME_MODE DB 1
  ; De quem é a vez
  TURN_NOW DB 'X'
  ; Símbolo da CPU
  CPU_SYMBOL DB 'O'
  ; Quantidade de jogadas
  MOVE_COUNT DB 0
  ; Se há vencedor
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

  MSG_TITLE DB '=== JOGO DA VELHA ==='
  LEN_TITLE EQU 21

  MSG_SEL1 DB '[1]'
  MSG_OPT1 DB ' Jogador vs Jogador'
  LEN_OPT1 EQU 19

  MSG_SEL2 DB '[2]'
  MSG_OPT2 DB ' Jogador vs Computador'
  LEN_OPT2 EQU 22

  MSG_SEL3 DB '[3]'
  MSG_OPT3 DB ' Sair'
  LEN_OPT3 EQU 5

  LEN_SEL EQU 3
  LEN_MENU_WIDTH EQU 25

  MSG_INPUT DB 'Digite [1], [2] ou [3]:  '
  LEN_INPUT EQU 25

  MSG_MODE_ERROR DB 'Modo invalido.'
  LEN_MODE_ERROR EQU 14

  ; ==========================================
  ; MENSAGENS DE JOGADA
  ; ==========================================

  MSG_TURN_X DB 'Jogador X'
  MSG_TURN_O DB 'Jogador O'
  LEN_MSG_PID EQU 9

  MSG_TURN DB 'Digite o lance [1-9]: $'
  LEN_MSG_TURN EQU 23

  MSG_INVALID DB 'Posicao invalida!'
  LEN_INVALID EQU 17

  MSG_BUSY DB 'Essa casa ja esta ocupada!'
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

  ; Carrega dados em DS

  MOV AX, @DATA
  MOV DS, AX

MENU:
  ; Inicia o modo vídeo 03H (texto)

  MOV AX, 0003H
  INT 10H

  CALL PRINT_MENU

  ; Lê o caractere digitado pelo usuário

  MOV AH, 01H
  INT 21H

  ; Se for 1, modo PvP

  CMP AL, '1'
  JE SET_PVP

  ; Se for 2, modo PvC

  CMP AL, '2'
  JE SET_PVC

  ; Se for 3, sair do jogo

  CMP AL, '3'
  JE ENCERRAR_JOGO

  ;caso o usuario aperte "ESC" (ESCAPE) --> sair da tela
  CMP AL, 27
  JE ENCERRAR_JOGO

  MOV AH, 03H
  XOR BH, BH
  INT 10H

  ; Se o modo (tecla inserida pelo user) for inválida, imprimir
  ; mensagem de erro

 ; Prepara e exibe a mensagem de erro centralizada 2 linhas abaixo
  ADD DH, 2                ; Desce 2 linhas a partir da posição atual do cursor
  LEA SI, MSG_MODE_ERROR   ; Carrega o endereço da string "Modo invalido."
  MOV CX, LEN_MODE_ERROR   ; Define o tamanho da mensagem em CX
  MOV BL, CLR_WARNING      ; Define a cor vermelha de aviso em BL
  CALL PRINT_CENTERED      ; Imprime a mensagem centralizada na tela

  ; Aguarda confirmação do usuário e reinicia o menu
  CALL ANY_KEY             ; Pausa o programa até qualquer tecla ser pressionada
  JMP MENU                 ; Volta ao início do menu para nova escolha

ENCERRAR_JOGO:
  ; Limpa a tela
  MOV AX, 0003H
  INT 10H

  MOV AX, 4C00H
  INT 21H

SET_PVP:
  MOV GAME_MODE, 1
  JMP START_MATCH

SET_PVC:
  MOV GAME_MODE, 2

START_MATCH:
  CALL RESET_BOARD
  ; Padrão: CPU joga como segundo (O)
  MOV CPU_SYMBOL, 'O'

  ; Se o modo não for PvC, pula sorteio
  CMP GAME_MODE, 2
  JNE GAME_LOOP

 ; Sorteia quem começa contra a CPU usando os centésimos de segundo
 ; Lê a hora do sistema (DL recebe os centésimos de segundo, de 0 a 99)
  MOV AH, 2CH              ; Função 2CH do DOS: obter hora do sistema
  INT 21H                  ; Executa a interrupção

  ; Isola o último bit de DL para sortear par (0) ou ímpar (1)
  AND DL, 1                ; Se DL for par -> 0; se for ímpar -> 1
  CMP DL, 0                ; Verifica se o resultado do sorteio foi 0
  JE GAME_LOOP             ; Se 0, mantém o padrão (humano = X, CPU = O) e inicia o jogo

  ; Se DL == 1, CPU começa e assume o símbolo X (TURN_NOW já é X)
  MOV CPU_SYMBOL, 'X'

GAME_LOOP:
  CALL DRAW_BOARD

  CMP GAME_MODE, 2
  JNE HUMAN_TURN

  ; Verifica se o turno atual pertence ao símbolo da CPU
  MOV AL, CPU_SYMBOL
  CMP TURN_NOW, AL
  JNE HUMAN_TURN

  CALL CPU_MOVE
  JMP CHECK_MOVE

HUMAN_TURN:
  CALL HUMAN_MOVE

CHECK_MOVE:
  CALL CHECK_WIN

  ; Se a saída for 0, o jogo continua
  CMP WINNER, 0
  JNE GAME_OVER

  CMP MOVE_COUNT, 9
  JE GAME_OVER

  ; Alterna o símbolo entre X e O
  XOR TURN_NOW, 17H
  JMP GAME_LOOP

GAME_OVER:
  CALL DRAW_BOARD

  MOV AH, 03H
  XOR BH, BH
  INT 10H

  ; Verifica empate primeiro
  CMP WINNER, 0
  JE SHOW_DRAW

  CMP GAME_MODE, 2
  JNE CHECK_HUMAN_WINNER

  ; No modo PvC, verifica se o vencedor foi a CPU (seja X ou O)
  MOV AL, CPU_SYMBOL
  CMP WINNER, AL
  JE SHOW_CPU_WIN

CHECK_HUMAN_WINNER:
  CMP WINNER, 'X'
  JE SHOW_X_WIN

  JMP SHOW_O_WIN

SHOW_DRAW:
  LEA SI, MSG_DRAW
  MOV BL, CLR_DRAW
  MOV CX, LEN_DRAW
  JMP PRINT_RESULT

SHOW_X_WIN:
  LEA SI, MSG_X_WINS
  MOV BL, CLR_X
  MOV CX, LEN_WIN
  JMP PRINT_RESULT

SHOW_O_WIN:
  LEA SI, MSG_O_WINS
  MOV BL, CLR_O
  MOV CX, LEN_WIN
  JMP PRINT_RESULT

SHOW_CPU_WIN:
  LEA SI, MSG_CPU_WINS
  MOV BL, CLR_CPU
  MOV CX, LEN_CPU_WIN

PRINT_RESULT:
  ADD DH, 2
  CALL PRINT_CENTERED

  ; Pergunta se deseja jogar novamente
  ADD DH, 2
  LEA SI, MSG_REPLAY
  MOV CX, LEN_REPLAY
  MOV BL, CLR_REPLAY
  CALL PRINT_CENTERED

  ; Posiciona o cursor no final da pergunta
  MOV AH, 02H
  ADD DL, LEN_REPLAY
  DEC DL
  INT 10H

  MOV AH, 01H
  INT 21H

  ; Se S/s, jogar novamente
  OR AL, 20H
  CMP AL, 's'
  JNE VOLTAR_MENU
  JMP START_MATCH

VOLTAR_MENU:
  JMP MENU

MAIN ENDP


; ==========================================
; REINICIALIZA O TABULEIRO
; ==========================================

RESET_BOARD PROC NEAR
  ; Entradas: nenhuma
  ; Saídas: zera MATRIX, MOVE_COUNT e WINNER e atualiza TURN_NOW para 'X'

  PUSH AX
  PUSH CX
  PUSH DI
  PUSH ES

  PUSH DS
  POP ES

  ; Zera todos os elementos da matriz
  CLD
  LEA DI, MATRIX
  MOV CX, 9
  XOR AL, AL
  REP STOSB

  MOV TURN_NOW, 'X'
  MOV MOVE_COUNT, 0
  MOV WINNER, 0

  POP ES
  POP DI
  POP CX
  POP AX

  RET

RESET_BOARD ENDP


; ==========================================
; JOGADA DO JOGADOR HUMANO
; ==========================================

HUMAN_MOVE PROC NEAR
  ; Entradas: nenhuma
  ; Saídas: atualiza MATRIX

  PUSH AX
  PUSH BX
  PUSH CX
  PUSH DX
  PUSH SI

ASK_MOVE:
  ; Redesenha o tabuleiro a cada atualização
  CALL DRAW_BOARD

  ; Verifica qual símbolo e qual cor usar
  CMP TURN_NOW, 'X'
  JE ASK_X

  LEA SI, MSG_TURN_O
  MOV BL, CLR_O
  JMP PRINT_PROMPT

ASK_X:
  LEA SI, MSG_TURN_X
  MOV BL, CLR_X

PRINT_PROMPT:
  ; Obtém a posição atual do cursor
  MOV AH, 03H
  XOR BH, BH
  INT 10H

  ADD DH, 2
  MOV CX, LEN_MSG_PID
  CALL PRINT_CENTERED

  ; Imprime a mensagem do lance centralizada
  MOV AH, 02H
  INC DH
  MOV DL, LEN_MSG_TURN
  CALL CENTER_TXT
  INT 10H

  LEA DX, MSG_TURN
  MOV AH, 09H
  INT 21H

  ; Lê o caractere digitado
  MOV AH, 01H
  INT 21H

  ; Verifica se a resposta está dentro do intervalo [1-9]
  CMP AL, '1'
  JB INVALID_MOVE

  CMP AL, '9'
  JA INVALID_MOVE

  ; Converte ASCII em índice de 0 a 8
  SUB AL, '1'
  XOR AH, AH
  MOV SI, AX

  LEA BX, MATRIX

  ; Verifica se a casa está livre
  MOV AL, [BX+SI]
  CMP AL, 0
  JNE OCCUPIED

  ; Grava X ou O
  MOV AL, TURN_NOW
  MOV [BX+SI], AL
  INC MOVE_COUNT

  JMP MOVE_OK

INVALID_MOVE:
  LEA SI, MSG_INVALID
  MOV CX, LEN_INVALID
  JMP SHOW_WARNING

OCCUPIED:
  LEA SI, MSG_BUSY
  MOV CX, LEN_BUSY

SHOW_WARNING:
  PUSH CX
  ; 03H altera CX
  ; Obtém a posição atual do cursor
  MOV AH, 03H
  XOR BH, BH
  INT 10H
  POP CX

  ADD DH, 2
  MOV BL, CLR_WARNING
  CALL PRINT_CENTERED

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
  ; Entradas: nenhuma
  ; Saídas:
  ; WINNER =  símbolo do vencedor ou
  ;           0 se não houver

  PUSH AX
  PUSH BX
  PUSH CX
  PUSH DI
  PUSH SI

  LEA SI, WIN_COMBOS
  LEA BX, MATRIX

  ; 8 condições possíveis de vitória
  MOV CX, 8

CHECK_LINE:

  ; Armazena o primeiro índice do combo
  ; no byte inferior de DI
  MOV DI, [SI]
  ; Zera o byte superior de DI
  AND DI, 0FFH

  ; Se o valor da posição analisada
  ; for zero, a sequência não contém um combo vencedor
  MOV AL, [BX+DI]
  CMP AL, 0
  JE NEXT_LINE

  ; Armazena o segundo índice do combo
  ; no byte inferior de DI
  MOV DI, [SI+1]
  ; Zera o byte superior de DI
  AND DI, 0FFH

  ; Se os valores das outras posições do combo
  ; não forem iguais ao da primeira,
  ; a sequência não contém um combo vencedor

  CMP AL, [BX+DI]
  JNE NEXT_LINE

  ; Armazena o terceiro índice do combo
  ; no byte inferior de DI
  MOV DI, [SI+2]
  ; Zera o byte superior de DI
  AND DI, 0FFH

  CMP AL, [BX+DI]
  JNE NEXT_LINE

  MOV WINNER, AL
  JMP END_CHECK

NEXT_LINE:
  ADD SI, 3
  LOOP CHECK_LINE

END_CHECK:
  POP SI
  POP DI
  POP CX
  POP BX
  POP AX

  RET

CHECK_WIN ENDP


; ==========================================
; BUSCA JOGADA TÁTICA DA CPU
; ==========================================

FIND_TACTIC PROC NEAR
  ; Varre as 8 combinações de WIN_COMBOS procurando uma linha com
  ; exatamente 2 ocorrências do símbolo em AL e 1 casa vazia.
  ; Entradas: AL = símbolo analisado ('X' ou 'O')
  ; Saídas:   AL = índice livre (0..8) ou 0FFH se não houver jogada tática

  PUSH BX
  PUSH CX
  PUSH DX
  PUSH SI
  PUSH DI

  LEA SI, WIN_COMBOS
  LEA BX, MATRIX
  MOV CX, 8
  XOR DL, DL               ; DL = 0 (referência para casa vazia)

TACTIC_LINE:
  ; DH conta ocorrências do símbolo; bit 7 (80H) marca linha bloqueada pelo oposto
  XOR DH, DH
  ; AH guarda o índice da casa vazia encontrada (0FFH = nenhuma ainda)
  MOV AH, 0FFH

  PUSH CX
  MOV CX, 3

TACTIC_CELL:
  ; Isola o índice do combo (byte) em DI para indexar MATRIX
  MOV DI, [SI]
  AND DI, 0FFH

  CMP [BX+DI], AL
  JE TACTIC_MATCH

  CMP [BX+DI], DL
  JE TACTIC_EMPTY

  ; Símbolo oposto encontrado: liga o bit 7 de DH para invalidar esta combinação
  OR DH, 80H
  JMP TACTIC_ADVANCE

TACTIC_MATCH:
  INC DH
  JMP TACTIC_ADVANCE

TACTIC_EMPTY:
  ; Registra o índice da casa livre candidata
  MOV AH, [SI]

TACTIC_ADVANCE:
  INC SI
  LOOP TACTIC_CELL

  POP CX

  ; Jogada tática válida exige: exatamente 2 símbolos (DH == 2, sem bit 7)
  ; e uma casa vazia registrada em AH
  CMP DH, 2
  JNE TACTIC_NEXT

  CMP AH, 0FFH
  JE TACTIC_NEXT

  ; Retorna o índice da jogada tática em AL
  MOV AL, AH
  JMP TACTIC_DONE

TACTIC_NEXT:
  LOOP TACTIC_LINE

  ; Nenhuma oportunidade de vitória ou bloqueio encontrada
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
; JOGADA AUTOMÁTICA DO COMPUTADOR
; ==========================================

CPU_MOVE PROC NEAR
  ; Executa o turno da CPU seguindo 4 níveis de prioridade:
  ; 1) Vencer | 2) Bloquear oponente | 3) Ocupar centro | 4) Primeira casa livre
  ; Entradas: nenhuma
  ; Saídas:   atualiza MATRIX e incrementa MOVE_COUNT

  PUSH AX
  PUSH BX
  PUSH SI

  LEA BX, MATRIX

  ; Prioridade 1 (Ataque): busca linha com 2 peças da CPU para vencer
  MOV AL, CPU_SYMBOL
  CALL FIND_TACTIC
  CMP AL, 0FFH
  JNE CPU_PLACE

  ; Prioridade 2 (Defesa): inverte X <-> O via XOR 17H para bloquear o humano
  MOV AL, CPU_SYMBOL
  XOR AL, 17H
  CALL FIND_TACTIC
  CMP AL, 0FFH
  JNE CPU_PLACE

  ; Prioridade 3 (Estratégia): ocupa o centro do tabuleiro (índice 4), se livre
  MOV AL, [BX+4]
  CMP AL, 0
  JNE CPU_FIND_FREE

  MOV AL, 4
  JMP CPU_PLACE

  ; Prioridade 4 (Fallback): percorre a matriz (0..8) e escolhe a 1ª casa livre
CPU_FIND_FREE:
  XOR SI, SI

CPU_SEARCH:
  CMP SI, 9
  JAE CPU_DONE

  MOV AL, [BX+SI]
  CMP AL, 0
  JE CPU_FOUND

  INC SI
  JMP CPU_SEARCH

CPU_FOUND:
  MOV AX, SI

CPU_PLACE:
  ; Converte o índice escolhido (em AL) para 16 bits e grava na matriz
  XOR AH, AH
  MOV SI, AX

  MOV AL, CPU_SYMBOL
  MOV [BX+SI], AL
  INC MOVE_COUNT

CPU_DONE:
  POP SI
  POP BX
  POP AX

  RET

CPU_MOVE ENDP


; ==========================================
; IMPRESSÃO DO MENU
; ==========================================

PRINT_MENU PROC NEAR
  ; Entradas: nenhuma
  ; Saídas: nenhuma

  PUSH AX
  PUSH BX
  PUSH CX
  PUSH DX
  PUSH SI

  ; Título centralizado
  MOV DH, H_CENTER
  SUB DH, 3
  LEA SI, MSG_TITLE
  MOV CX, LEN_TITLE
  MOV BL, CLR_MENU_TITLE
  CALL PRINT_CENTERED

  ; Opção 1
  INC DH
  MOV DL, LEN_MENU_WIDTH
  CALL CENTER_TXT
  MOV AH, 02H
  INT 10H

  ; Número da opção
  LEA SI, MSG_SEL1
  MOV CX, LEN_SEL
  MOV BL, CLR_MENU_SEL
  CALL PRINT_STR

  ADD DL, LEN_SEL
  INT 10H

  ; Descrição da opção
  LEA SI, MSG_OPT1
  MOV CX, LEN_OPT1
  MOV BL, CLR_MENU_OPT
  CALL PRINT_STR

  ; Opção 2
  INC DH
  SUB DL, LEN_SEL
  INT 10H

  ; Número da opção
  LEA SI, MSG_SEL2
  MOV CX, LEN_SEL
  MOV BL, CLR_MENU_SEL
  CALL PRINT_STR

  ADD DL, LEN_SEL
  INT 10H

  ; Descrição da opção
  LEA SI, MSG_OPT2
  MOV CX, LEN_OPT2
  MOV BL, CLR_MENU_OPT
  CALL PRINT_STR

  ; Opção 3
  INC DH
  SUB DL, LEN_SEL
  INT 10H

  ; Número da opção
  LEA SI, MSG_SEL3
  MOV CX, LEN_SEL
  MOV BL, CLR_MENU_SEL
  CALL PRINT_STR

  ADD DL, LEN_SEL
  INT 10H

  ; Descrição da opção
  LEA SI, MSG_OPT3
  MOV CX, LEN_OPT3
  MOV BL, CLR_MENU_OPT
  CALL PRINT_STR

  ; Instrução
  ADD DH, 2
  LEA SI, MSG_INPUT
  MOV CX, LEN_INPUT
  MOV BL, CLR_MENU_INST
  CALL PRINT_CENTERED

  ; Posiciona o cursor depois da instrução
  MOV AH, 02H
  ADD DL, LEN_INPUT
  DEC DL
  INT 10H

  POP SI
  POP DX
  POP CX
  POP BX
  POP AX

  RET

PRINT_MENU ENDP


; ==========================================
; FUNÇÕES AUXILIARES DE TEXTO
; ==========================================

; Retorna a coluna do cursor que permite centralizar o texto
CENTER_TXT PROC NEAR
  ; Entradas:
  ;     DL = Número de caracteres
  ; Saídas:
  ;     DL = Coluna inicial centralizada

  SHR DL, 1
  NEG DL
  ADD DL, W_CENTER
  RET
CENTER_TXT ENDP


; Imprime uma string centralizada na linha
PRINT_CENTERED PROC NEAR
  ; Entradas:
  ;     DH = Linha
  ;     CX = Tamanho
  ;     DS:SI = String
  ;     BL = Atributo
  ; Saídas: nenhuma

  PUSH AX

  MOV AH, 02H
  XOR BH, BH
  MOV DL, CL
  CALL CENTER_TXT
  INT 10H

  CALL PRINT_STR

  POP AX
  RET
PRINT_CENTERED ENDP


; Imprime uma string com atributo
PRINT_STR PROC NEAR
  ; Entradas:
  ;     BH = Página
  ;     DS:SI = Início da string
  ;     BL = Atributo
  ;     CX = Tamanho da string
  ; Saídas: nenhuma

  PUSH AX
  PUSH CX
  PUSH SI

  MOV AH, 09H
  STD
  ADD SI, CX
  DEC SI

PRINT_LOOP:
  LODSB
  INT 10H
  LOOP PRINT_LOOP

  CLD

  POP SI
  POP CX
  POP AX

  RET
PRINT_STR ENDP


; ==========================================
; MENSAGEM "APERTE QUALQUER TECLA"
; ==========================================

ANY_KEY PROC NEAR
  ; Entradas:
  ; DH = Linha atual do cursor
  ; Saídas: nenhuma

  PUSH AX
  PUSH BX
  PUSH CX
  PUSH DX
  PUSH SI

  ; Esconde o cursor
  MOV AH, 01H
  MOV CH, 20H
  INT 10H

  INC DH
  LEA SI, MSG_ANY_KEY
  MOV CX, LEN_ANY_KEY
  MOV BL, CLR_HINT
  CALL PRINT_CENTERED

  MOV AH, 01H
  INT 21H

  ; Restaura o tamanho do cursor
  MOV AH, 01H
  MOV CH, 06H
  INT 10H

  POP SI
  POP DX
  POP CX
  POP BX
  POP AX

  RET

ANY_KEY ENDP


; ==========================================
; IMPRIME O TABULEIRO
; ==========================================

DRAW_BOARD PROC NEAR
  ; Entradas: nenhuma
  ; Saídas: nenhuma

  PUSH AX
  PUSH CX
  PUSH DX
  PUSH SI
  PUSH DI
  PUSH ES

  CLD

  MOV AX, 0003H
  INT 10H

  MOV AX, VIDEO_SEG
  MOV ES, AX

  LEA SI, MATRIX
  MOV DI, ADDR_TAB
  MOV AL, '1'
  MOV CX, 3

LIN:
  PUSH CX
  MOV CX, 3
  PUSH DI

COL:
  MOV AH, CLR_PLACEHOLDERS
  PUSH AX

  ; Se o elemento for 0, imprime o número
  ; da posição
  MOV AL, DS:[SI]
  CMP AL, 0
  JE PRINT_POS

  CMP AL, 'X'
  JE PRINT_X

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
  ; Pula a última impressão do separador
  CMP CX, 1
  JE SKIP_PRINT_VSEP

  ; Espaçamento de 1 caractere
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

; Escreve o separador horizontal com atributo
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

  ; Posiciona o cursor abaixo do tabuleiro
  MOV AH, 02H
  MOV BH, 00H
  MOV DX, 0A00H
  INT 10H

  POP ES
  POP DI
  POP SI
  POP DX
  POP CX
  POP AX

  RET

DRAW_BOARD ENDP

END MAIN
