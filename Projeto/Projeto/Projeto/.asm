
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
	strFim		db 13, 10, "FIM DO JOGO - prima uma tecla", 13, 10, 0

	bufEcra		db 2048 dup(0)			; buffer onde se constroi o ecra do jogo

	; TOP 5 / LOG ------------------------------------------------------
	REG_LEN		equ 56					; tamanho de cada registo do TOP5.txt
	TOP_MAX		equ 5
	nomeTop5	db "TOP5.txt", 0
	nomeLog		db "log.txt", 0
	strTop5Cab	db "GERACAO CELULAS JOGADOR", 14 dup(' '), "DATA", 5 dup(' '), "HORA", 13, 10, 0
	strSemTop	db "Ainda nao existem pontuacoes.", 13, 10, 0
	tempoSys	dw 8 dup(0)				; SYSTEMTIME (16 bytes)
	lidosF		dd 0					; numero de bytes lidos pelo ReadFile
	recNovo		db REG_LEN dup(0)
	top5Buf		db REG_LEN*TOP_MAX dup(0)
	logBuf		db 256 dup(0)

	; GUARDAR / CARREGAR -----------------------------------------------
	GAM_LEN		equ 4+100+4+4+dimMatriz	; tamanho do ficheiro de jogo .GAM, 912 bytes
	temJogo		dd 0					; quando (1) tem jogo em memoria, (0) nao
	gamBuf		db GAM_LEN dup(0)
	nomeGam		db 160 dup(0)
	nomeFich	db 128 dup(0)
	strPedeFich	db "Nome do ficheiro: ", 0
	strSemJogo	db "Nao ha nenhum jogo para guardar.", 13, 10, 0
	strGuardado	db "Jogo guardado em: ", 0
	strErroFich	db "Erro ao gravar o ficheiro.", 13, 10, 0
	strErroLer	db "Ficheiro nao encontrado ou invalido.", 13, 10, 0

.code
main proc
	sub rsp, 28h
	call IniciaConsola
	call mainMenu
	xor ecx, ecx
	call ExitProcess
main endp

;==============================================================================================================
; CONSOLA
; obtem os handles de entrada e saida, e activa o modo de consola para receber eventos de rato e teclas
;==============================================================================================================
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

		cmp word ptr inrec, 2			; se é (2) houve um evento de rato
		jne espera
		cmp dword ptr inrec+16, 0		;  tipo de evento = clique (0) ou movimento (1)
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
		cmp word ptr inrec, 1			
		jne espera
		cmp dword ptr inrec+4, 0		; evita a tecla ser lida duas vezes (ignora tecla libertada)
		je espera
		movzx eax, byte ptr inrec+14	; o caracter ASCII da tecla carregada
		test eax, eax
		jz espera						; tecla sem caracter (shift, setas...)
	add rsp, 28h
	ret
lerTecla endp

; lerLinha: RDI = buffer, EDX = maximo de caracteres. Le ate ENTER, com eco e BACKSPACE.
lerLinha proc
	PROLOG
	mov rbx, rdi						; inicio do buffer
	mov r12d, edx
	add r12, rbx						; r12 = limite do buffer
	nextc:
		call lerTecla
		cmp al, 13						; enter -> fim
		je fim
		cmp al, 8						; backspace -> apaga
		je apagar
		cmp al, 32
		jb nextc						; ignora caracteres de controlo
		cmp rdi, r12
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
lerLinha endp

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
		call WaitForSingleObject		; devolve 0 se ha evento, 258 se timeout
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
		rep stosb						;copia o byte al para [rdi] ecx vezes
		mov temJogo, 1
		call limpar_ecra
		call preJogo
		jmp menu
	opCarregar:							; ainda por implementar
		call limpar_ecra
		call carregarJogo
		test eax, eax
		jnz menu
		call limpar_ecra
		call preJogo
		jmp menu
	opGuardar:							; ainda por implementar
		call guardarJogo
		jmp menu
	opTop5:								; ainda por implementar
		call limpar_ecra
		call mostraTop5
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
	sub rsp, 28h
	lea rdi, nome
	mov edx, 99
	call lerLinha
	add rsp, 28h
	ret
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
	mov r10d, 10						;divisor
	mov r11d, ecx						;contador de digitos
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
		call desenharMatriz		;linha 652 do codigo
		call lerClique			
		call traduzirClique		;linha 705 do codigo
		call interacao			;devolve tres valores: 0 = continua, 1 = iniciar, 2 = sair (linha 739 do codigo)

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
		call fimJogo
	EPILOG
jogo endp

; novaGeracao: aplica as regras de Conway a matrizAtual, guarda em matrizProx,
; copia de volta e actualiza geracao e celulas. Bordas: fora do tabuleiro = morto.
novaGeracao proc
	PROLOG
	xor r14d, r14d						; celulas vivas na nova geracao
	xor r12d, r12d						; linha
	lea r8, matrizAtual
	lea r9, matrizProx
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
		add eax, esi					; linha do vizinho = linha + dy
		cmp eax, LINHAS
		jae prox_dx						;Unsigned: apanha tambem o negativo, o que é bom, porque fora do tabuleiro = morto
		mov edx, r13d
		add edx, edi					; coluna do vizinho
		cmp edx, COLUNAS
		jae prox_dx
		imul eax, eax, COLUNAS			;indice = Y*COLUNAS + X
		add eax, edx					; 1 = vizinho vivo, 0 = vizinho morto
		movzx ecx, byte ptr [r8+rax]
		add ebx, ecx					; numero de vizinhos vivos
	prox_dx:
		inc edi
		cmp edi, 1
		jle dx_loop
		inc esi
		cmp esi, 1
		jle dy_loop

		mov eax, r12d					;linha (Y) da celula
		imul eax, eax, COLUNAS			;indice = Y*COLUNAS + X
		add eax, r13d					; coluna (X) da celula -> rax = indice da celula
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
		mov [r9+rax], cl				; grava o estado novo na matrizProx
		add r14d, ecx					; conta celulas vivas na nova geracao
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
	call numParaAscii					;escreve geracao com 3 digitos

	lea rsi, strCel
	call copiaStr
	mov eax, celulas
	mov ecx, 4
	call numParaAscii					;escreve celulas com 4 digitos

	lea rsi, strBotoes
	call copiaStr
;=======================================================================================
;Tabuleiro de jogo: '.' = celula morta, 'o' = celula viva, CRLF no fim de cada linha
;=======================================================================================
	lea rsi, matrizAtual
	mov r12d, LINHAS
	loop_linhas:
		mov r13d, COLUNAS
		loop_colunas:
			mov al, '.'
			cmp byte ptr [rsi], 0		; se o byte é != 0, a celula está viva
			je morta
			mov al, 'o'
		morta:
			mov [rdi], al				; escreve o caracter no buffer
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
	sub r8, rdx							;numero de bytes a escrever (posicao final[r8] - posicao inicial[rdx])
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

	lea r8, matrizAtual				; aponta direitamente para a celula clicada
	xor byte ptr [r8+rax], 1			; inverte a celula, se estava viva passa a morta e vice-versa
	mov geracao, 0					; alterou celulas: reinicia as geracoes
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
;==============================================================================
; FICHEIROS: TOP 5 E LOG
;==============================================================================
ESPACOS MACRO n
	mov al, ' '
	mov ecx, n
	rep stosb
ENDM

; abreFicheiro: RCX = nome, EDX = acesso, R8D = disposicao -> RAX = handle (-1 = erro)
abreFicheiro proc
	sub rsp, 38h						; 32 de shadow + 24 para os args 5 a 7
	mov qword ptr [rsp+20h], r8			; 5: disposicao
	mov qword ptr [rsp+28h], 80h		; 6: FILE_ATTRIBUTE_NORMAL
	mov qword ptr [rsp+30h], 0			; 7: sem template
	xor r8d, r8d						; 3: sem partilha
	xor r9d, r9d						; 4: sem seguranca
	call CreateFileA
	add rsp, 38h
	ret
abreFicheiro endp

; escreveFicheiro: RCX = handle, RDX = buffer, R8 = nr de bytes -> EAX (0 = falhou)
escreveFicheiro proc
	sub rsp, 28h
	lea r9, escritos
	mov qword ptr [rsp+20h], 0
	call WriteFile
	add rsp, 28h
	ret
escreveFicheiro endp

; leFicheiro: RCX = handle, RDX = buffer, R8 = max de bytes -> EAX (0 = falhou), lidosF = lidos
leFicheiro proc
	sub rsp, 28h
	lea r9, lidosF
	mov qword ptr [rsp+20h], 0
	call ReadFile
	add rsp, 28h
	ret
leFicheiro endp

; registarLog: acrescenta a log.txt  AAAAMMDD:HHMMSS:NOME:GGG:CCCC
registarLog proc
	PROLOG
	lea rcx, tempoSys
	call GetLocalTime
	lea rdi, logBuf

	movzx eax, word ptr tempoSys		; ano
	mov ecx, 4
	call numParaAscii
	movzx eax, word ptr tempoSys+2		; mes
	mov ecx, 2
	call numParaAscii
	movzx eax, word ptr tempoSys+6		; dia
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], ':'
	inc rdi
	movzx eax, word ptr tempoSys+8		; hora
	mov ecx, 2
	call numParaAscii
	movzx eax, word ptr tempoSys+10		; minuto
	mov ecx, 2
	call numParaAscii
	movzx eax, word ptr tempoSys+12		; segundo
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], ':'
	inc rdi
	lea rsi, nome
	call copiaStr
	mov byte ptr [rdi], ':'
	inc rdi
	mov eax, geracao
	mov ecx, 3
	call numParaAscii
	mov byte ptr [rdi], ':'
	inc rdi
	mov eax, celulas
	mov ecx, 4
	call numParaAscii
	mov byte ptr [rdi], 13
	mov byte ptr [rdi+1], 10
	add rdi, 2
	mov r12, rdi						; fim da linha

	lea rcx, nomeLog
	mov edx, 4							; FILE_APPEND_DATA
	mov r8d, 4							; OPEN_ALWAYS
	call abreFicheiro
	cmp rax, -1
	je fim
	mov rbx, rax						;guarda handle para fechar depois
	mov rcx, rbx						;1º arg: de escreveficheiro
	lea rdx, logBuf
	mov r8, r12
	sub r8, rdx							; bytes a escrever
	call escreveFicheiro				
	mov rcx, rbx						;1º arg: de closehandle
	call CloseHandle
	fim:
	EPILOG
registarLog endp

; montaRegisto: constroi em recNovo a linha do Top 5 (REG_LEN bytes, com CRLF)
;   GGG     CCCC    NOME(20) AA/MM/DD HH:MM:SS
montaRegisto proc
	PROLOG
	lea rcx, tempoSys
	call GetLocalTime
	lea rdi, recNovo

	mov eax, geracao
	mov ecx, 3
	call numParaAscii
	ESPACOS 5
	mov eax, celulas
	mov ecx, 4
	call numParaAscii
	ESPACOS 4

	lea rsi, nome						; nome com 20 colunas, completado com espacos
	mov ecx, 20
	copia:
		mov al, ' '
		cmp byte ptr [rsi], 0
		je poe
		mov al, [rsi]
		inc rsi
	poe:
		mov [rdi], al
		inc rdi
		dec ecx
		jnz copia
	ESPACOS 1

	movzx eax, word ptr tempoSys		; AA/MM/DD
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], '/'
	inc rdi
	movzx eax, word ptr tempoSys+2
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], '/'
	inc rdi
	movzx eax, word ptr tempoSys+6
	mov ecx, 2
	call numParaAscii
	ESPACOS 1

	movzx eax, word ptr tempoSys+8		; HH:MM:SS
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], ':'
	inc rdi
	movzx eax, word ptr tempoSys+10
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], ':'
	inc rdi
	movzx eax, word ptr tempoSys+12
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], 13
	mov byte ptr [rdi+1], 10
	EPILOG
montaRegisto endp

; atualizaTop5: le TOP5.txt, insere o jogo actual se entrar nos 5 melhores
; (ordenado por numero de celulas, decrescente) e volta a gravar o ficheiro.
atualizaTop5 proc
	PROLOG
	call montaRegisto

	xor r12d, r12d						; r12 = n de registos existentes no ficheiro
	lea rcx, nomeTop5
	mov edx, 80000000h					; GENERIC_READ
	mov r8d, 3							; OPEN_EXISTING
	call abreFicheiro
	cmp rax, -1
	je sem_ficheiro						; ainda nao existe: comeca vazio
	mov rbx, rax
	mov rcx, rbx
	lea rdx, top5Buf
	mov r8d, REG_LEN*TOP_MAX
	call leFicheiro						;lê até 280 bytes (5 registos de 56 bytes cada)
	test eax, eax
	jz fecha_leitura
	mov eax, lidosF
	xor edx, edx
	mov ecx, REG_LEN
	div ecx								; EAX = quociente = nº de registos completos
	mov r12d, eax						; registos completos lidos
	fecha_leitura:
		mov rcx, rbx
	call CloseHandle
	sem_ficheiro:
		xor r13d, r13d						; r13 = posicao de insercao
	procura:
		cmp r13d, r12d
		jae encontrou
		mov eax, r13d
		imul eax, eax, REG_LEN
		lea r8, top5Buf
		mov ecx, [r8+rax+8]				; celulas do registo (4 digitos ASCII)
		bswap ecx
		lea r9, recNovo
		mov edx, [r9+8]					; celulas do novo registo
		bswap edx
		cmp edx, ecx					; digitos com zeros: ordem lexicografica = numerica
		ja achou						; o novo tem mais celulas
		inc r13d
		jmp procura
	encontrou:
		cmp r13d, TOP_MAX
	jae fim								; nao entra no Top 5

	mov r14d, r12d						; r14 = novo numero de registos (max 5)
	inc r14d
	cmp r14d, TOP_MAX
	jbe tamanho_ok
	mov r14d, TOP_MAX
	tamanho_ok:
		mov r15d, r14d
		dec r15d
	desloca:							; empurra os registos para baixo
		cmp r15d, r13d
		jbe insere
		mov eax, r15d
		imul eax, eax, REG_LEN
		lea rdi, top5Buf
		add rdi, rax					; destino = registo i
		lea rsi, [rdi-REG_LEN]			; origem  = registo i-1
		mov ecx, REG_LEN
		rep movsb
		dec r15d
		jmp desloca
	insere:
		mov eax, r13d
		imul eax, eax, REG_LEN
		lea rdi, top5Buf
		add rdi, rax
		lea rsi, recNovo
		mov ecx, REG_LEN
		rep movsb

	lea rcx, nomeTop5
	mov edx, 40000000h					; GENERIC_WRITE
	mov r8d, 2							; CREATE_ALWAYS
	call abreFicheiro
	cmp rax, -1
	je fim
	mov rbx, rax
	mov eax, r14d
	imul eax, eax, REG_LEN
	mov r8d, eax						; bytes a escrever
	mov rcx, rbx
	lea rdx, top5Buf
	call escreveFicheiro
	mov rcx, rbx
	call CloseHandle
	fim:
	EPILOG
atualizaTop5 endp

; fimJogo: chamado quando o jogo acaba (SAIR ou paragem automatica)
fimJogo proc
	sub rsp, 28h
	cmp celulas, 0						; sem celulas nao entra no Top 5
	je so_log
	call atualizaTop5
	so_log:
	call registarLog
	add rsp, 28h
	ret
fimJogo endp

; mostraTop5: mostra TOP5.txt e espera uma tecla (ou 10 s)
mostraTop5 proc
	PROLOG
	lea rsi, strTop5Cab
	call escreveStr
	lea rcx, nomeTop5
	mov edx, 80000000h
	mov r8d, 3
	call abreFicheiro
	cmp rax, -1
	je vazio
	mov rbx, rax
	mov rcx, rbx
	lea rdx, top5Buf
	mov r8d, REG_LEN*TOP_MAX
	call leFicheiro
	mov r12d, lidosF
	test eax, eax
	jnz fecha
	xor r12d, r12d
	fecha:
	mov rcx, rbx
	call CloseHandle
	test r12d, r12d
	jz vazio
	lea rdx, top5Buf
	mov r8d, r12d
	call escreveBuf
	jmp espera
	vazio:
	lea rsi, strSemTop
	call escreveStr
	espera:
	call esperaTecla10s
	EPILOG
mostraTop5 endp

;==============================================================================
; GUARDAR / CARREGAR  (ficheiro .GAM = dump binario do estado)
;   offset   0  "GAM1"          (4 bytes, assinatura)
;   offset   4  nome            (100 bytes)
;   offset 104  geracao         (4 bytes)
;   offset 108  celulas         (4 bytes)
;   offset 112  tabuleiro       (LINHAS*COLUNAS bytes)
;==============================================================================
; montaGam: copia o estado actual para gamBuf
montaGam proc
	sub rsp, 28h
	lea rdi, gamBuf
	mov dword ptr [rdi], 314D4147h		; "GAM1"
	lea rdi, gamBuf+4
	lea rsi, nome
	mov ecx, 100
	rep movsb
	mov eax, geracao
	mov dword ptr gamBuf+104, eax
	mov eax, celulas
	mov dword ptr gamBuf+108, eax
	lea rdi, gamBuf+112
	lea rsi, matrizAtual
	mov ecx, dimMatriz
	rep movsb
	add rsp, 28h
	ret
montaGam endp

; montaNomeGam: nomeGam = NOME_AAAAMMDD_HHMMSS.GAM  (caracteres proibidos em nomes -> '_')
montaNomeGam proc
	PROLOG
	lea rcx, tempoSys
	call GetLocalTime
	lea rsi, nome
	lea rdi, nomeGam
	san_loop:
		mov al, [rsi]
		test al, al					;se é 0, string acabou
		jz san_fim					;troca os caracteres proibidos por '_' e poe em nomeGam
		cmp al, 32					
		jb san_troca
		cmp al, '<'
		je san_troca
		cmp al, '>'
		je san_troca
		cmp al, ':'
		je san_troca
		cmp al, '"'
		je san_troca
		cmp al, '/'
		je san_troca
		cmp al, '\'
		je san_troca
		cmp al, '|'
		je san_troca
		cmp al, '?'
		je san_troca
		cmp al, '*'
		jne san_poe
	san_troca:
		mov al, '_'
	san_poe:						;escreve caracter em nomeGam e avanca
		mov [rdi], al
		inc rsi
		inc rdi
		jmp san_loop
	san_fim:
	mov byte ptr [rdi], '_'
	inc rdi
	movzx eax, word ptr tempoSys		; ano
	mov ecx, 4
	call numParaAscii
	movzx eax, word ptr tempoSys+2		; mes
	mov ecx, 2
	call numParaAscii
	movzx eax, word ptr tempoSys+6		; dia
	mov ecx, 2
	call numParaAscii
	mov byte ptr [rdi], '_'
	inc rdi
	movzx eax, word ptr tempoSys+8		; hora
	mov ecx, 2
	call numParaAscii
	movzx eax, word ptr tempoSys+10		; minuto
	mov ecx, 2
	call numParaAscii
	movzx eax, word ptr tempoSys+12		; segundo
	mov ecx, 2
	call numParaAscii
	mov dword ptr [rdi], 4D41472Eh		; ".GAM"
	mov byte ptr [rdi+4], 0
	EPILOG
montaNomeGam endp

; guardarJogo: grava o estado actual em NOME_DATA_HORA.GAM e volta ao menu
guardarJogo proc
	PROLOG
	call limpar_ecra
	cmp temJogo, 0
	jne tem
	lea rsi, strSemJogo
	call escreveStr
	call esperaTecla10s
	jmp sai
	tem:
	call montaGam
	call montaNomeGam
	lea rcx, nomeGam
	mov edx, 40000000h					; GENERIC_WRITE
	mov r8d, 2							; CREATE_ALWAYS
	call abreFicheiro
	cmp rax, -1
	je erro
	mov rbx, rax
	mov rcx, rbx
	lea rdx, gamBuf
	mov r8d, GAM_LEN
	call escreveFicheiro
	mov r12d, eax
	mov rcx, rbx
	call CloseHandle					; fecha sempre
	test r12d, r12d
	jz erro
	cmp escritos, GAM_LEN				; escreveu tudo?
	jne erro
	lea rsi, strGuardado
	call escreveStr
	lea rsi, nomeGam
	call escreveStr
	lea rsi, paragrafo
	call escreveStr
	call esperaTecla10s
	jmp sai
	erro:
	lea rsi, strErroFich
	call escreveStr
	call esperaTecla10s
	sai:
	EPILOG
guardarJogo endp

; acrescentaExt: se nomeFich nao terminar em .GAM (maiusculas ou minusculas), acrescenta-o
acrescentaExt proc
	lea rsi, nomeFich
	mov rdi, rsi
	ext_fim:							; procura o fim do texto
		cmp byte ptr [rdi], 0
		je ext_achou
		inc rdi
		jmp ext_fim
	ext_achou:
	mov rax, rdi
	sub rax, rsi						; comprimento do nome
	cmp rax, 4
	jb ext_poe							; curto demais para ter extensao
	mov eax, dword ptr [rdi-4]
	or eax, 20202020h					; passa letras a minusculas
	cmp eax, 6D61672Eh					; ".gam"
	je ext_tem
	ext_poe:
	mov dword ptr [rdi], 4D41472Eh		; ".GAM"
	mov byte ptr [rdi+4], 0
	ext_tem:
	ret
acrescentaExt endp

; carregarJogo: pede o nome, carrega o estado. EAX = 0 ok | 1 falhou (ja mostrou erro)
carregarJogo proc
	PROLOG
	lea rsi, strPedeFich
	call escreveStr
	lea rdi, nomeFich
	mov edx, 120
	call lerLinha
	call acrescentaExt					; aceita o nome com ou sem .GAM

	lea rcx, nomeFich
	mov edx, 80000000h					; GENERIC_READ
	mov r8d, 3							; OPEN_EXISTING
	call abreFicheiro
	cmp rax, -1
	je falha
	mov rbx, rax
	mov rcx, rbx
	lea rdx, gamBuf
	mov r8d, GAM_LEN
	call leFicheiro
	mov r12d, eax
	mov rcx, rbx
	call CloseHandle
	test r12d, r12d
	jz falha
	cmp lidosF, GAM_LEN					; ficheiro completo?
	jne falha
	cmp dword ptr gamBuf, 314D4147h		; assinatura "GAM1"?
	jne falha

	lea rsi, gamBuf+4
	lea rdi, nome
	mov ecx, 100
	rep movsb
	mov byte ptr nome+99, 0
	mov eax, dword ptr gamBuf+104
	mov geracao, eax
	lea rsi, gamBuf+112
	lea rdi, matrizAtual
	mov ecx, dimMatriz
	rep movsb

	lea rsi, matrizAtual				; normaliza para 0/1 e recontaa celulas
	mov ecx, dimMatriz
	xor edx, edx
	norm:
		cmp byte ptr [rsi], 0
		je norm_morta
		mov byte ptr [rsi], 1
		inc edx
	norm_morta:
		inc rsi
		dec ecx
		jnz norm
	mov celulas, edx
	mov temJogo, 1
	xor eax, eax
	jmp sai
	falha:
	lea rsi, strErroLer
	call escreveStr
	call esperaTecla10s
	mov eax, 1
	sai:
	EPILOG
carregarJogo endp

end