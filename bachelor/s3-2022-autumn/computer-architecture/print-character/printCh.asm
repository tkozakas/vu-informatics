; Programa: Nr. ---
; Užduoties sąlyga: ---
; Atliko: Vardas Pavardė

.model small
.stack 100h
	MAX_BUFF = 100 
.data
	request		db 'Programa simboliu eilute pakeicia didziosiomis raidemis:', 0Dh, 0Ah, 'Iveskite simboliu eilute:', 0Dh, 0Ah
	error_len	db 'Negali buti tuscia eilute',0Dh, 0Ah, '$'
	result    	db 0Dh, 0Ah, 'Rezultatas:', 0Dh, 0Ah, '$'
	buffer		db MAX_BUFF
	input 		db ?
	buffer_data	db MAX_BUFF dup (0)

.code
 
start:
	MOV ax, @data                   ; perkelti data i registra ax
	MOV ds, ax                      ; perkelti ax (data) i data segmenta
	 
	
	; Isvesti uzklausa
	MOV ah, 09h
	MOV dx, offset request
	; LEA dx request
	int 21h

input_request:
	; skaityti eilute
	MOV dx, offset buffer           ; skaityti i buffer offseta 
	MOV ah, 0Ah                     ; eilutes skaitymo subprograma
	INT 21h                         ; dos'o INTeruptas

	; kartoti
	MOV cl, buffer[1]                    ; idedam i cl kiek simboliu is viso
	cmp byte ptr input, 0
	jz error
	 
	; isvesti: rezultatas 
	MOV ah, 09h
	MOV dx, offset result
	int 21h
	
	MOV si, offset buffer_data       ; priskirti source index'ui bufferio koordinates
	xor ch, ch
	mov cl, input
char:
	LODSB                        	; imti is ds:si stringo dali ir dedame i al 
	MOV ah, 2                    	; isvedimui vieno simbolio

	cmp al, 'a'
	jb not_letter
	cmp al, 'z'
	ja not_letter
	xor al, 32

not_letter:
	MOV dl, al                    	; i dl padeti simboli is al
	INT 21h                        	; dos'o INTeruptas

	loop char	 
	; JMP ending                      	; jei bh = 0 , programa baigia darba
	 
	MOV ax, 4c00h 		        ; griztame i dos'a
	INT 21h                        	; dos'o INTeruptas
	 
error:
	MOV ah, 09h
	MOV dx, offset error_len
	INT 21h
	JMP input_request
end start
