; Programa: Nr. 1 (3)
; Užduoties sąlyga: 3. Parašykite programą, kuri įvestoje simbolių eilutėje didžiąsias ASCII raides pakeičia mažosiomis. Pvz.: įvedus aBcDEf54 turi atspausdinti abcdef54
; Atliko: Tomas Kozakas

.model small
.stack 100h
	MAX_BUFF = 200
.data
	; allocatinam stringui vieta ir 0Dh, 0Ah - kodai reiskia endlinas, '$' - simbolis reiskiantis iki kur allocating vietos stringui (8bit)
	request		db 'Programa simboliu eiluteje didziasias raides pakeicia mazosiomis.', 0Dh, 0Ah, 'Iveskite simboliu eilute (max 100 raidziu):', 0Dh, 0Ah, '$'
	error_len	db 0Dh, 0Ah, 'Negali buti tuscia eilute.', 0Dh, 0Ah, '$'
	result    	db 0Dh, 0Ah, 'Rezultatas:', 0Dh, 0Ah, '$'

	; allocatinam vietos bufferiui
	buffer		db MAX_BUFF 		; max buffer
	; uzpildame inputa su ?, kuris reiskia kad values neiniciliazotos
	input 		db ?				; kiek iveda
	; reiskia 100 nuliu viduj buffer_data
	buffer_data	db MAX_BUFF dup (0) ; zmogaus ivesti simboliai

.code
 
start:
	mov ax, @data                   ; perkelti data i registra ax
	mov ds, ax                      ; perkelti ax (data) i data segmenta

input_request:	 
	; Isvesti uzklausa
	mov ah, 09h 					; ikelt funkcija su kodu 9 i AH, stringo isvedimui
	mov dx, offset request			; "$" baigtos requesto eilutes adresa ikelt i dx
	int 21h							; iskviest interrupta 21h su codu 9

	; skaityti eilute
	mov dx, offset buffer           ; ikelt bufferi i dx
	mov ah, 0Ah                     ; eilutes skaitymo subprograma
	int 21h                         ; iskviest interrupta 21h su codu 0Ah

	; kartoti
	mov cl, buffer[1]                   ; idedam i cl, kiek isviso yra simboliu bufferyje
	cmp byte ptr input, 0				; comparinam ar inputas yra tuscia eilute
	je error							; jumpinam i erroro funkcija, jeigu tuscia
	 
	; isvesti: rezultatas 
	mov ah, 09h							; ikelt funkcija su kodu 9 i AH, stringo isvedimui
	mov dx, offset result				; "$" baigtos resultato eilutes adresa ikelt i dx
	int 21h								;
	
	mov si, offset buffer_data       ; priskirti source index'ui bufferio koordinates
	xor ch, ch						 ; greiciausias metodas priskirti eax nuli 0
	mov cl, input					 ; ikelt i cl musu inputa
char:
	LODSB                        	; ima is ds:si viena stringo byta ir ideda i al
	 
	mov ah, 2                    	; i ah ikelt funkcija su kodu 2, kuri isveda viena simboli
    
	cmp al, 'A'
	jb not_letter
	cmp al, 'Z'
	ja not_letter
	or	al, 20h			            ; tam, kad padaryti al-e saugoma simboli mazaja raide rekia or su Bit 20h
not_letter:
	mov dl, al                    	; i dl ikelt simboli is al
	int 21h                        	; iskviest interrupta 21h, kad veiktu funkcija su kodu 2 AH
	loop char	 					; griztam i char funkcijos pradzia

pabaiga:
	mov ax, 4c00h 		        	; atiduodam kontrole operatiniai systemai dos 
	int 21h                        	; interruptas
error:
	mov ah, 09h						; i ah ikelt funkcija su codu 9 AH, stringo isvedimui
	mov dx, offset error_len		; i dx ikelt "$" baigtos erroro eilutes adresa
	int 21h							; iskviest iterrupta 21h su kodu 9 AH
	jmp pabaiga 				; jumpinam atgal i input_requesta
   
end start
