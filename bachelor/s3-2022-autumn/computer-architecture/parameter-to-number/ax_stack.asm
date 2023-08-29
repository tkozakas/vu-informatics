.model small
.stack 100h

.data
	
.code

start:
	xor	cl, cl		; i�valyti skaitmen� kiek�
	mov	bx, 10		; dalinti reik�s i� 10

	mov     ax, es:[81h]	; programos paleidimo parametrai rasomi segmente es, pradedant 129 (arba 81h) baitu, i ax isirasom 2 baitus, i kuriuos rodo es:[81h]
	cmp     al, 0dh		; tikrinam, ar tai ne pabaigos simbolis
	je      default

	;; imti pirm� parametr�, ir i�vesti jo skaitin� reik�m�
	mov	al, ah		; tik pirmas simbolis
	xor	ah, ah		; i�valyti antr�
	jmp	asc2

default:	
	mov	ax, 65535	; paruo�ti i�vedimui de�imtain� skai�i�, max 2 baitai, t.y. 2^16 - 1 = 65536 - 1 = 65535

asc2:
	inc	cl
	
	xor	dx, dx		; i�valyti dx, nes �ia bus liekana po div
	div	bx              ; div ax/bx, ir liekana padedama dx
	push	dx		; pad�ti skaitmen�
	
	cmp 	ax, 0		; jei jau skai�ius i�dalintas
        jz 	print  	        ; tai eiti � pabaig�
        jmp 	asc2            ; kitu atveju imti kit� skaitmen�

print:
        mov	ah, 2            ; atspausdinti skaitmenis
        pop	dx
	add	dx, '0'
        int	21h
	dec	cl
	jnz	print
	
	mov 	ah, 4ch 	; sustabdyti programa - http://www.computing.dcu.ie/~ray/teaching/CA296/notes/8086_bios_and_dos_interrupts.html#int21h_4Ch
	mov 	al, 0 		; be klaidu = 0
	int 	21h             ; 21h -  dos pertraukimmas - http://www.computing.dcu.ie/~ray/teaching/CA296/notes/8086_bios_and_dos_interrupts.html#int21h
end start
