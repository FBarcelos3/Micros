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

	strGeracao db 0, "Geracao: %d", 10, 0
	strCelulas db 10, "Celulas: %d", 10, 0

.code
main proc
	mov rdi, offset nome
	call QuemEsTu
	call menuJogo
	ret
main endp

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

	mov rcx, offset strGeracao
	mov edx, offset geracao
	call printf 
	mov rcx, offset strCelulas
	mov edx, offset celulas
	call printf

	pop RDI
	add rsp, 40

	menuJogo endp
ret



















end