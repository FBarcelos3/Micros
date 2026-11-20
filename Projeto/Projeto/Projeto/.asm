 includelib msvcrt.lib
 includelib ucrt.lib
 includelib legacy_stdio_definitions.lib
 includelib kernel32.lib

extern putchar:proc
extern _getch:proc
extern printf:proc

extern GetStdHandle:proc
extern SetConsoleMode:proc
extern ReadConsoleInputA:proc

extern exit:proc
extern system:proc

PROLOG MACRO
		push rbp
		mov rbp, rsp
		push rbx
		push rsi
		push rdi
		push r12
		push r13
		push r14
		push r15
		sub rsp, 98h
ENDM

EPILOG MACRO
		add rsp, 98h
		pop r15
		pop r14
		pop r13
		pop r12
		pop rdi
		pop rsi
		pop rbx
		pop rbp
		ret
ENDM

.data
	clsCmd db "cls", 0
	
	;CREDITOS --------------------------------
	fmtLinha db "%s", 10, 0
	fmtCred    db "%-24s%s", 10, 0

	credTitulo db "++++++++++++ CREDITOS +++++++++++++", 0
	credNomes  db "Nomes", 0
	credNumero db "Numero", 0

	nomeFranc  db "Francisco Barcelos", 0
	numFranc   db "74071", 0
	nomeMaur   db "Mauricio Silva", 0
	numMaur    db "74588", 0
	nomeGuil   db "Guilherme Guerreiro", 0
	numGuil    db "74047", 0
	;----------------------------------------

	;MENU------------------------------------
	strTitle db "*********** JOGO DA VIDA ***********", 13, 10, 0
	strGeracao db "Geracao: %.3d", 32, 32, 0
	strCelulas db "Celulas: %.3d", 10,  0
	strJogar db "Jogar", 10, 0
	strCarregar db "Carregar", 10, 0
	strGuardar db "Guardar", 10, 0
	strTop5 db "Top 5", 10, 0
	strCreditos db "Creditos", 10, 0
	strSair db "Sair", 10, 0

	;Butões do menu, Y, Xinicial, X final, Codigo do botão
	menuButtons db 3, 10, 14 ,1			; Jogar
				db 4, 10, 17 ,2			; Carregar
				db 5, 10, 16, 3			;Guardar
				db 6, 10, 14, 4			;Top5
				db 7, 10, 17, 5			;Creditos
				db 8, 10, 13, 16		;Sair
				db 0FFh					; Fim da tabela

	menuLarg db 5, 8, 7, 5, 8, 4
	MENU_Prim_But equ 1
	MENU_Ult_But equ 6
	hIn    dq 0							; handle do teclado/rato
	inrec  db 20 dup(0)					; um INPUT_RECORD (20 bytes)
	nlido  dd 0							; nº de eventos lidos
	;---------------------------------------

	;QUEM ES TU--------------------------------
	paragrafo db 13, 10, 0
	nome db 100 dup(0)
	asknome db "Nome do jogador: ", 0
	;----------------------------------------

	;JOGO--------------------------------------
	celulas dd 0
	geracao dd 0
	
	;Matriz........
	LINHAS equ 20
	COLUNAS equ 40
	dimMatriz equ LINHAS*COLUNAS

	MatrizAtual db dimMatriz dup(0)
	MatrizProx db dimMatriz dup(0)

	celviva db "o", 0
	celmorta db ".", 0

	strHeaderJogo db "GERACAO: %.3d CELULAS: %.4d INICIAR SAIR", 10, 0

.code
main proc
	mov rdi, offset nome
	call mainMenu
	ret
main endp

;_____________________________________________________________________________________________________________________________________

IniciaConsola proc
	sub rsp, 40
	mov rcx, -10						; STD_INPUT_HANDLE
	call GetStdHandle
	mov hIn, rax
	mov rcx, rax
	mov edx, 90h						; ENABLE_MOUSE_INPUT (10h) + ENABLE_EXTENDED_FLAGS (80h)
	call SetConsoleMode
	add rsp, 40
	ret
IniciaConsola endp

LerClique proc
	sub rsp, 40
	espera:
		mov rcx, hIn
		lea rdx, inrec					; onde o evento é guardado
		mov r8d, 1						; ler 1 evento
		lea r9, nlido
		call ReadConsoleInputA			; bloqueia até haver um evento

		cmp word ptr inrec, 2			; EventType: 2 = evento do rato
		jne espera
		test dword ptr inrec+8, 1		; botão esquerdo carregado?
		jz espera
		cmp dword ptr inrec+16, 0		; 0 = clique normal (não movimento nem duplo clique)
		jne espera

		movzx eax, word ptr inrec+4		; X
		movzx edx, word ptr inrec+6		; Y
		add rsp, 40
	
	ret
LerClique endp

OpcaoEscolhida proc
	sub edx, MENU_Prim_But				; EDX = opção (linha menos a do título)
	jl fora								; clicou no título ou acima
	cmp edx, MENU_Ult_But
	jge fora							; clicou abaixo da última opção
	lea r8, menuLarg
	movzx ecx, byte ptr [r8+rdx]		; largura do texto dessa opção
	cmp eax, ecx
	jge fora							; clicou à direita do texto
	mov eax, edx						; devolve o número da opção
	ret
	fora:
		mov eax, -1
	ret
OpcaoEscolhida endp

limpar_ecra proc
    sub rsp, 40							; Alinha a stack (obrigatório em x64 para chamadas C)
    lea rcx, clsCmd						; Carrega o endereço da string "cls" no registo RCX (ou push para x86)
    call system							; Executa system("cls")
    add rsp, 40							; Restaura a stack
    ret
limpar_ecra endp
;_____________________________________________________________________________________________________________________________________

mainMenu proc
	push RDI
	sub rsp, 40
	mov rcx, offset strTitle
	call printf
	mov rcx, offset strJogar
	call printf
	mov rcx, offset strCarregar
	call printf
	mov rcx, offset strGuardar
	call printf
	mov rcx, offset strTop5
	call printf
	mov rcx, offset strCreditos
	call printf
	mov rcx, offset strSair
	call printf
	
	call IniciaConsola

	espera:
	call LerClique
	call OpcaoEscolhida
	test eax, eax
	js espera							; -1: clicou fora, continua à espera

	cmp eax, 0
	je opJogar
	cmp eax, 1
	je opCarregar
	cmp eax, 2
	je opGuardar
	cmp eax, 3
	je opTop5
	cmp eax, 4
	je opCreditos
	jmp opSair

	opJogar:
		call QuemEsTu
		call limpar_ecra
		mov word ptr geracao, 0
		mov word ptr celulas, 0
		call Jogo
		call limpar_ecra
		jmp mainMenu
		ret
	opCarregar:
		mov rcx, offset strCarregar
		call printf		
		ret
	opGuardar:
		mov rcx, offset strGuardar
		call printf
		ret
	opTop5:
		mov rcx, offset strTop5
		call printf
		ret
	opCreditos:
		call limpar_ecra
		call creditos
		call _getch
		call limpar_ecra
		jmp mainMenu
		ret
	opSair:
		add rsp, 40
		pop rdi
		xor rcx, rcx
		call exit

	add rsp, 40
	pop rdi
ret
mainMenu endp

QuemEsTu proc
	sub rsp, 40
	mov rsi, offset asknome
	call texto
	call readnome
	add rsp, 40
	ret
QuemEsTu endp

texto proc
	push RSI
	sub rsp, 32

nextc:
    movzx rcx, byte ptr [rsi]
    test cl, cl
    jz fim
    call putchar
    inc rsi
    jmp nextc
fim:
    add rsp, 32
    pop RSI
    ret
texto endp

readnome proc
	push RDI
	sub rsp, 32

nextc:
	call _getch
	cmp al, 13              
	je fim
	cmp al, 8               
	je apagar

	mov byte ptr [rdi], al  
	inc rdi
	movzx rcx, al
	call putchar            
	jmp nextc

apagar:
	cmp rdi, [rsp+32]       
	je nextc                
	dec rdi                 
	mov rcx, 8
	call putchar            
	mov rcx, 32
	call putchar            
	mov rcx, 8
	call putchar            
	jmp nextc

fim:
	mov rcx, offset paragrafo
	call printf
	mov byte ptr [rdi], 0
	add rsp, 32
	pop RDI                
	ret
readnome endp

Jogo proc
	call desenharMatriz
	call _getch
ret
Jogo endp

desenharMatriz proc
    push rbx
    push rsi
    push r12
    push r13
    sub rsp, 32

    ; 1. Imprimir Cabeçalho (Geracao e Celulas)
    mov rcx, offset strHeaderJogo
    movzx edx, word ptr geracao
    movzx r8d, word ptr celulas
    call printf

    lea rsi, MatrizAtual
    xor r12, r12                ; r12 = índice de linhas (0 até LINHAS-1)

loop_linhas:
    cmp r12, LINHAS
    jge fim_desenhar

    xor r13, r13                ; r13 = índice de colunas (0 até COLUNAS-1)

loop_colunas:
    cmp r13, COLUNAS
    jge fim_colunas

    ; Verificar se a célula está viva ou morta
    mov al, byte ptr [rsi]
    cmp al, 0
    je celulaMorta

    lea rcx, celviva            ; Imprimir 'o'
    call printf
    jmp proximo_coluna

celulaMorta:
    lea rcx, celmorta           ; Imprimir '.'
    call printf

proximo_coluna:
    inc rsi                     ; Avança para o próximo elemento na matriz
    inc r13
    jmp loop_colunas

fim_colunas:					; Quebra de linha no fim de cada linha da matriz
    mov rcx, 10                 ; '\n'
    call putchar

    inc r12
    jmp loop_linhas

fim_desenhar:
    add rsp, 32
    pop r13
    pop r12
    pop rsi
    pop rbx
    ret
desenharMatriz endp

creditos proc
	sub rsp, 40

	lea rcx, fmtLinha
	lea rdx, credTitulo
	call printf

	lea rcx, fmtCred
	lea rdx, credNomes
	lea r8, credNumero
	call printf

	lea rcx, fmtCred
	lea rdx, nomeFranc
	lea r8, numFranc
	call printf

	lea rcx, fmtCred
	lea rdx, nomeMaur
	lea r8, numMaur
	call printf

	lea rcx, fmtCred
	lea rdx, nomeGuil
	lea r8, numGuil
	call printf
	add rsp, 40
	ret
creditos endp
end