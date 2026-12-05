<<<<<<< Updated upstream
=======
;==============================================================================
; JOGO DA VIDA - versao sem C runtime (apenas kernel32)
; Funcoes usadas: GetStdHandle, SetConsoleMode, ReadConsoleInputA,
;                 WaitForSingleObject, GetTickCount, WriteFile, ExitProcess
; (CreateFileA, ReadFile, CloseHandle, GetLocalTime ficam para Guardar/Carregar/
;  Top5/log, que ainda nao estao implementados)
;
; Compilar:  ml64 /c jogo_da_vida.asm
; Linkar:    link /subsystem:console /entry:main jogo_da_vida.obj kernel32.lib
;==============================================================================
>>>>>>> Stashed changes
includelib kernel32.lib

extern GetStdHandle:proc
extern SetConsoleMode:proc
extern ReadConsoleInputA:proc
extern WaitForSingleObject:proc
extern GetTickCount:proc
extern GetLocalTime:proc
extern CreateFileA:proc
extern ReadFile:proc
extern WriteFile:proc
extern CloseHandle:proc
extern ExitProcess:proc

; Prologo/epilogo para procedimentos que usam registos nao volateis.
; 8 pushes + endereco de retorno = 72 bytes; 72 + 98h (152) = 224 = multiplo de 16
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
	ESC				equ 1Bh
	MODO_ENTRADA	equ 0098h			; EXTENDED(80h) + WINDOW(08h) + MOUSE(10h); sem QuickEdit/Line/Echo
	MODO_SAIDA		equ 0007h			; PROCESSED + WRAP + VIRTUAL_TERMINAL

	hIn			dq 0
	hOut		dq 0
	inrec		db 20 dup(0)			; um INPUT_RECORD (20 bytes)
	nlido		dd 0
	escritos	dd 0
	charBuf		db 0, 0

	; sequencias de escape (terminal virtual)
	seqLimpa	db ESC, "[2J", ESC, "[H"
	SEQLIMPA_LEN equ $ - seqLimpa
	seqApaga	db 8, 32, 8				; recuar, apagar, recuar

	; MENU -----------------------------------------------------------
	strTitle	db "*********** JOGO DA VIDA ***********", 13, 10, 0
	strJogar	db "Jogar", 13, 10, 0
	strCarregar	db "Carregar", 13, 10, 0
	strGuardar	db "Guardar", 13, 10, 0
	strTop5		db "Top 5", 13, 10, 0
	strCreditos	db "Creditos", 13, 10, 0
	strSair		db "Sair", 13, 10, 0

	menuLarg	db 5, 8, 7, 5, 8, 4
	MENU_Prim_But equ 1
	MENU_N_Opcoes equ 6

	; CREDITOS (colunas pre-formatadas: nome ocupa 24 colunas) ---------
	credTitulo	db "++++++++++++ CREDITOS +++++++++++++", 13, 10, 0
	credNomes	db "Nomes", 19 dup(' '), "Numero", 13, 10, 0
	credFranc	db "Francisco Barcelos", 6 dup(' '), "74071", 13, 10, 0
	credMaur	db "Mauricio Silva", 10 dup(' '), "74588", 13, 10, 0
	credGuil	db "Guilherme Guerreiro", 5 dup(' '), "74047", 13, 10, 0

	; NOME -------------------------------------------------------------
	paragrafo	db 13, 10, 0
	nome		db 100 dup(0)
	asknome		db "Nome do jogador: ", 0

	; JOGO -------------------------------------------------------------
	celulas		dd 0
	geracao		dd 0

	LINHAS		equ 20
	COLUNAS		equ 40
	dimMatriz	equ LINHAS*COLUNAS

	matrizAtual	db dimMatriz dup(0)
	matrizProx	db dimMatriz dup(0)

	; Cabecalho: "GERACAO: 000 CELULAS: 0000 INICIAR SAIR"
	;             colunas: INICIAR = 27..33   SAIR = 35..38
	strGer		db "GERACAO: ", 0
	strCel		db " CELULAS: ", 0
	strBotoes	db " INICIAR SAIR", 13, 10, 0
	INICIAR_INI	equ 27
	INICIAR_FIM	equ 33
	SAIR_INI	equ 35
	SAIR_FIM	equ 38
<<<<<<< Updated upstream
=======
	strFim		db 13, 10, "FIM DO JOGO - prima uma tecla", 13, 10, 0
>>>>>>> Stashed changes

	bufEcra		db 2048 dup(0)			; buffer onde se constroi o ecra do jogo

.code
;==============================================================================
; Ponto de entrada (sem CRT: o linker usa /entry:main)
; No arranque RSP = 8 (mod 16); sub 28h alinha a 16.
;==============================================================================
main proc
	sub rsp, 28h
	call IniciaConsola
	call mainMenu
	xor ecx, ecx
	call ExitProcess
main endp

;==============================================================================
; CONSOLA
;==============================================================================
IniciaConsola proc
	sub rsp, 28h
	mov ecx, -10						; STD_INPUT_HANDLE
	call GetStdHandle
	mov hIn, rax
	mov ecx, -11						; STD_OUTPUT_HANDLE
	call GetStdHandle
	mov hOut, rax

	mov rcx, hIn
	mov edx, MODO_ENTRADA
	call SetConsoleMode
	mov rcx, hOut
	mov edx, MODO_SAIDA
	call SetConsoleMode
	add rsp, 28h
	ret
IniciaConsola endp

; escreveBuf: RDX = buffer, R8 = numero de bytes -> escreve na consola
escreveBuf proc
	sub rsp, 28h
	mov rcx, hOut
	lea r9, escritos
	mov qword ptr [rsp+20h], 0
	call WriteFile
	add rsp, 28h
	ret
escreveBuf endp

; escreveStr: RSI = string terminada em 0 (RSI nao e alterado)
escreveStr proc
	sub rsp, 28h
	mov rdx, rsi
	xor r8d, r8d
	contar:
		cmp byte ptr [rsi+r8], 0
		je fim
		inc r8
		jmp contar
	fim:
	call escreveBuf
	add rsp, 28h
	ret
escreveStr endp

; escreveChar: CL = caracter
escreveChar proc
	sub rsp, 28h
	mov charBuf, cl
	lea rdx, charBuf
	mov r8d, 1
	call escreveBuf
	add rsp, 28h
	ret
escreveChar endp

limpar_ecra proc
	sub rsp, 28h
	lea rdx, seqLimpa
	mov r8d, SEQLIMPA_LEN
	call escreveBuf
	add rsp, 28h
	ret
limpar_ecra endp

;==============================================================================
; ENTRADA
;==============================================================================
; lerClique: espera clique esquerdo -> EAX = X (coluna), EDX = Y (linha)
lerClique proc
	sub rsp, 28h
	espera:
		mov rcx, hIn
		lea rdx, inrec
		mov r8d, 1
		lea r9, nlido
		call ReadConsoleInputA			; bloqueia ate haver um evento

		cmp word ptr inrec, 2			; MOUSE_EVENT?
		jne espera
		cmp dword ptr inrec+16, 0		; 0 = clique real (nao movimento)
		jne espera
		test dword ptr inrec+8, 1		; botao esquerdo carregado?
		jz espera

		movzx eax, word ptr inrec+4		; X
		movzx edx, word ptr inrec+6		; Y
	add rsp, 28h
	ret
lerClique endp

; lerTecla: espera uma tecla carregada com caracter ASCII -> EAX = caracter
lerTecla proc
	sub rsp, 28h
	espera:
		mov rcx, hIn
		lea rdx, inrec
		mov r8d, 1
		lea r9, nlido
		call ReadConsoleInputA
		cmp word ptr inrec, 1			; KEY_EVENT?
		jne espera
		cmp dword ptr inrec+4, 0		; bKeyDown (ignora tecla libertada)
		je espera
		movzx eax, byte ptr inrec+14	; AsciiChar
		test eax, eax
		jz espera						; tecla sem caracter (shift, setas...)
	add rsp, 28h
	ret
lerTecla endp

; esperaTecla10s: espera qualquer tecla; volta passados 10 s sem tecla.
; Usa a diferenca de GetTickCount, porque o rato tambem acorda a espera.
esperaTecla10s proc
	PROLOG
	call GetTickCount
	mov ebx, eax						; instante inicial
	ciclo:
		call GetTickCount
		sub eax, ebx					; tempo decorrido (sem sinal)
		cmp eax, 10000
		jae fim
		mov edx, 10000
		sub edx, eax					; tempo que falta
		mov rcx, hIn
		call WaitForSingleObject
		test eax, eax					; != 0 -> timeout
		jnz fim

		mov rcx, hIn
		lea rdx, inrec
		mov r8d, 1
		lea r9, nlido
		call ReadConsoleInputA
		cmp word ptr inrec, 1
		jne ciclo
		cmp dword ptr inrec+4, 0
		je ciclo
	fim:
	EPILOG
esperaTecla10s endp

;==============================================================================
; MENU
;==============================================================================
desenhaMenu proc
	sub rsp, 28h
	lea rsi, strTitle
	call escreveStr
	lea rsi, strJogar
	call escreveStr
	lea rsi, strCarregar
	call escreveStr
	lea rsi, strGuardar
	call escreveStr
	lea rsi, strTop5
	call escreveStr
	lea rsi, strCreditos
	call escreveStr
	lea rsi, strSair
	call escreveStr
	add rsp, 28h
	ret
desenhaMenu endp

; EAX = X, EDX = Y  ->  EAX = opcao (0..5) ou -1
OpcaoEscolhidaMenu proc
	sub edx, MENU_Prim_But				; EDX = opcao (linha menos a do titulo)
	jl fora
	cmp edx, MENU_N_Opcoes
	jge fora
	lea r8, menuLarg
	movzx ecx, byte ptr [r8+rdx]		; largura do texto dessa opcao
	cmp eax, ecx
	jge fora							; clicou a direita do texto
	mov eax, edx
	ret
	fora:
		mov eax, -1
	ret
OpcaoEscolhidaMenu endp

mainMenu proc
	sub rsp, 28h
	menu:
		call limpar_ecra
		call desenhaMenu
	espera:
		call lerClique
		call OpcaoEscolhidaMenu
		test eax, eax
		js espera						; -1: clicou fora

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
		mov geracao, 0
		mov celulas, 0
		lea rdi, matrizAtual			; tabuleiro limpo
		mov ecx, dimMatriz
		xor eax, eax
		rep stosb
		call limpar_ecra
		call preJogo
		jmp menu
	opCarregar:							; ainda por implementar
		call limpar_ecra
		lea rsi, strCarregar
		call escreveStr
		call esperaTecla10s
		jmp menu
	opGuardar:							; ainda por implementar
		call limpar_ecra
		lea rsi, strGuardar
		call escreveStr
		call esperaTecla10s
		jmp menu
	opTop5:								; ainda por implementar
		call limpar_ecra
		lea rsi, strTop5
		call escreveStr
		call esperaTecla10s
		jmp menu
	opCreditos:
		call limpar_ecra
		call creditos
		jmp menu
	opSair:
		xor ecx, ecx
		call ExitProcess
mainMenu endp

;==============================================================================
; NOME DO JOGADOR
;==============================================================================
QuemEsTu proc
	sub rsp, 28h
	call limpar_ecra
	lea rsi, asknome
	call escreveStr
	call readnome
	add rsp, 28h
	ret
QuemEsTu endp

readnome proc
	PROLOG
	lea rbx, nome						; inicio do buffer
	mov rdi, rbx						; posicao actual
	nextc:
		call lerTecla
		cmp al, 13
		je fim
		cmp al, 8
		je apagar
		cmp al, 32
		jb nextc						; ignora caracteres de controlo
		lea rdx, [rbx+99]
		cmp rdi, rdx
		jae nextc						; buffer cheio
		mov [rdi], al
		inc rdi
		mov cl, al
		call escreveChar				; eco
		jmp nextc
	apagar:
		cmp rdi, rbx
		je nextc
		dec rdi
		lea rdx, seqApaga
		mov r8d, 3
		call escreveBuf
		jmp nextc
	fim:
		mov byte ptr [rdi], 0
		lea rsi, paragrafo
		call escreveStr
	EPILOG
readnome endp

;==============================================================================
; AUXILIARES DE TEXTO
;==============================================================================
; copiaStr: copia a string em RSI para [RDI] (sem o 0); avanca RSI e RDI
copiaStr proc
	copia:
		mov al, [rsi]
		test al, al
		jz fim
		mov [rdi], al
		inc rsi
		inc rdi
		jmp copia
	fim:
	ret
copiaStr endp

; numParaAscii: EAX = valor, ECX = numero de digitos, RDI = destino
; escreve os digitos com zeros a esquerda e avanca RDI
numParaAscii proc
	lea r9, [rdi+rcx]					; fim do campo
	mov r8, r9
	mov r10d, 10
	mov r11d, ecx
	digito:
		test r11d, r11d
		jz fim
		xor edx, edx
		div r10d						; EAX = quociente, EDX = resto
		add dl, '0'
		dec r9
		mov [r9], dl
		dec r11d
		jmp digito
	fim:
	mov rdi, r8
	ret
numParaAscii endp

;==============================================================================
; JOGO
;==============================================================================
; preJogo: desenhar -> ler clique -> traduzir -> interagir -> (iniciar | sair)
preJogo proc
	sub rsp, 28h
	ciclo:
		call desenharMatriz
		call lerClique
		call traduzirClique
		call interacao

		cmp eax, 1
		je iniciarJogo
		cmp eax, 2
		je sair
		jmp ciclo

	iniciarJogo:
		call jogo
	sair:
	add rsp, 28h
	ret
preJogo endp

<<<<<<< Updated upstream
jogo proc
	ret
jogo endp

=======
; jogo: ciclo das geracoes. Acorda no maximo de 50 em 50 ms para ouvir o rato,
; e avanca uma geracao de 500 em 500 ms. Pára quando:
;   - o utilizador clica em SAIR
;   - nao ha celulas vivas
;   - todas as celulas estao vivas
jogo proc
	PROLOG
	call GetTickCount
	mov ebx, eax						; instante da ultima geracao
	ciclo:
		cmp celulas, 0
		je fimAuto
		cmp celulas, dimMatriz
		je fimAuto

		mov rcx, hIn
		mov edx, 50						; acorda ao fim de 50 ms no maximo
		call WaitForSingleObject
		test eax, eax					; 0 = ha um evento para ler
		jnz sem_evento

		mov rcx, hIn
		lea rdx, inrec
		mov r8d, 1
		lea r9, nlido
		call ReadConsoleInputA
		cmp word ptr inrec, 2			; MOUSE_EVENT?
		jne sem_evento
		cmp dword ptr inrec+16, 0		; clique real
		jne sem_evento
		test dword ptr inrec+8, 1		; botao esquerdo
		jz sem_evento
		movzx eax, word ptr inrec+4		; X
		movzx edx, word ptr inrec+6		; Y
		test edx, edx					; so a linha do cabecalho interessa
		jnz sem_evento
		cmp eax, SAIR_INI
		jb sem_evento
		cmp eax, SAIR_FIM
		jbe fimSair

	sem_evento:
		call GetTickCount
		mov ecx, eax
		sub ecx, ebx					; diferenca sem sinal (sobrevive ao wrap)
		cmp ecx, 500
		jb ciclo
		mov ebx, eax					; novo instante
		call novaGeracao
		call desenharMatriz
		jmp ciclo

	fimAuto:
		lea rsi, strFim					; mostra o resultado final
		call escreveStr
		call esperaTecla10s
	fimSair:
	EPILOG
jogo endp

; novaGeracao: aplica as regras de Conway a matrizAtual, guarda em matrizProx,
; copia de volta e actualiza geracao e celulas. Bordas: fora do tabuleiro = morto.
novaGeracao proc
	PROLOG
	xor r14d, r14d						; celulas vivas na nova geracao
	xor r12d, r12d						; linha
	nl_linhas:
		xor r13d, r13d					; coluna
	nl_colunas:
		xor ebx, ebx					; vizinhos vivos
		mov esi, -1						; dy
	dy_loop:
		mov edi, -1						; dx
	dx_loop:
		mov eax, esi
		or eax, edi
		jz prox_dx						; (0,0) e a propria celula
		mov eax, r12d
		add eax, esi					; linha do vizinho
		cmp eax, LINHAS
		jae prox_dx						; unsigned: apanha tambem o negativo
		mov edx, r13d
		add edx, edi					; coluna do vizinho
		cmp edx, COLUNAS
		jae prox_dx
		imul eax, eax, COLUNAS
		add eax, edx
		lea r8, matrizAtual
		movzx ecx, byte ptr [r8+rax]
		add ebx, ecx
	prox_dx:
		inc edi
		cmp edi, 1
		jle dx_loop
		inc esi
		cmp esi, 1
		jle dy_loop

		mov eax, r12d					; indice da celula
		imul eax, eax, COLUNAS
		add eax, r13d
		lea r8, matrizAtual
		xor ecx, ecx					; ECX = estado novo (0 = morta)
		cmp byte ptr [r8+rax], 0
		jne esta_viva
		cmp ebx, 3						; morta com 3 vizinhos nasce
		jne gravar
		mov ecx, 1
		jmp gravar
	esta_viva:
		cmp ebx, 2						; viva com 2 ou 3 vizinhos sobrevive
		je sobrevive
		cmp ebx, 3
		jne gravar
	sobrevive:
		mov ecx, 1
	gravar:
		lea r9, matrizProx
		mov [r9+rax], cl
		add r14d, ecx
		inc r13d
		cmp r13d, COLUNAS
		jb nl_colunas
		inc r12d
		cmp r12d, LINHAS
		jb nl_linhas

	lea rsi, matrizProx					; matrizProx -> matrizAtual
	lea rdi, matrizAtual
	mov ecx, dimMatriz
	rep movsb
	mov celulas, r14d
	inc geracao
	EPILOG
novaGeracao endp

>>>>>>> Stashed changes
; desenharMatriz: constroi o ecra todo num buffer e escreve-o com um so WriteFile
desenharMatriz proc
	PROLOG
	lea rdi, bufEcra

	mov byte ptr [rdi], ESC				; ESC [ H -> cursor ao canto (sem piscar)
	mov byte ptr [rdi+1], '['
	mov byte ptr [rdi+2], 'H'
	add rdi, 3

	lea rsi, strGer
	call copiaStr
	mov eax, geracao
	mov ecx, 3
	call numParaAscii

	lea rsi, strCel
	call copiaStr
	mov eax, celulas
	mov ecx, 4
	call numParaAscii

	lea rsi, strBotoes
	call copiaStr

	lea rsi, matrizAtual
	mov r12d, LINHAS
	loop_linhas:
		mov r13d, COLUNAS
		loop_colunas:
			mov al, '.'
			cmp byte ptr [rsi], 0
			je morta
			mov al, 'o'
		morta:
			mov [rdi], al
			inc rdi
			inc rsi
			dec r13d
			jnz loop_colunas
		mov byte ptr [rdi], 13
		mov byte ptr [rdi+1], 10
		add rdi, 2
		dec r12d
		jnz loop_linhas

	lea rdx, bufEcra
	mov r8, rdi
	sub r8, rdx							; numero de bytes a escrever
	call escreveBuf
	EPILOG
desenharMatriz endp

; EAX = X, EDX = Y -> EAX = indice na matriz | -1 INICIAR | -2 SAIR | -3 fora
traduzirClique proc
	test edx, edx
	jz topo
	cmp edx, LINHAS
	ja fora
	cmp eax, COLUNAS
	jae fora
	dec edx								; linha 1 do ecra = linha 0 da matriz
	imul edx, edx, COLUNAS
	add eax, edx						; indice = (Y-1)*COLUNAS + X
	ret

	topo:
		cmp eax, INICIAR_INI
		jb fora
		cmp eax, INICIAR_FIM
		jbe iniciar
		cmp eax, SAIR_INI
		jb fora
		cmp eax, SAIR_FIM
		jbe sair
		jmp fora
	iniciar:
		mov eax, -1
		ret
	sair:
		mov eax, -2
		ret
	fora:
		mov eax, -3
	ret
traduzirClique endp

; EAX = codigo de traduzirClique -> EAX = 0 continua | 1 iniciar | 2 sair
interacao proc
	cmp eax, -1
	je iniciarJogo
	cmp eax, -2
	je sair
	cmp eax, -3
	je ignorar

	lea r8, matrizAtual
	xor byte ptr [r8+rax], 1			; inverte a celula
	cmp byte ptr [r8+rax], 1
	je celulaViva
	dec celulas
	xor eax, eax
	ret
	celulaViva:
		inc celulas
		xor eax, eax
		ret
	iniciarJogo:
		mov eax, 1
		ret
	ignorar:
		xor eax, eax
		ret
	sair:
		mov eax, 2
	ret
interacao endp

;==============================================================================
; CREDITOS
;==============================================================================
creditos proc
	sub rsp, 28h
	lea rsi, credTitulo
	call escreveStr
	lea rsi, credNomes
	call escreveStr
	lea rsi, credFranc
	call escreveStr
	lea rsi, credMaur
	call escreveStr
	lea rsi, credGuil
	call escreveStr
	call esperaTecla10s					; tecla ou 10 s -> volta ao menu
	add rsp, 28h
	ret
creditos endp
end