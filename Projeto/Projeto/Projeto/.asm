 includelib ucrt.lib
 includelib legacy_stdio_definitions.lib
extern putchar:proc
extern _getch:proc
extern printf:proc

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
	paragrafo db 13, 10, 0
	nome db 100 dup(0)
	asknome db "Nome do jogador: ", 0

	celulas dw 0
	geracao dw 0
	; Strings para printf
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
	menuButtons db 3, 10, 14 ,1; Jogar
				db 4, 10, 17 ,2; Carregar
				db 5, 10, 16, 3;Guardar
				db 6, 10, 14, 4;Top5
				db 7, 10, 17, 5;Creditos
				db 8, 10, 13, 16;Sair
				db 0FFh; Fim da tabela

.code
main proc
	mov rdi, offset nome
	call mainMenu
	ret
main endp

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



	add rsp, 40
	pop rdi
	ret
	mainMenu endp

QuemEsTu proc
	mov rsi, offset asknome
	call texto
	call readnome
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

menuJogo proc
	push RDI
	sub rsp, 40
	xor rcx, rcx

	mov rcx, offset strGeracao
	movzx edx, word ptr geracao
	call printf 

	mov rcx, offset strCelulas
	movzx edx, word ptr celulas
	call printf

	add rsp, 40
	pop rdi
	menuJogo endp
ret



















end