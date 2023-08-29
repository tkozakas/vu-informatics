; Programa: Nr. 2
; Užduoties sąlyga:
;; 1. Programa, kurios parametrai - failų vardai.
;; Išveda kiekvieno failo statistinius duomenis:
;; kiek buvo simbolių, kiek buvo žodžių, kiek mažųjų raidžių, kiek didžiųjų.
; Atliko: Tomas Kozakas

.model small
.stack 100H
MAX_BUFF = 100
JUMPS ; auto generate inverted condition jmp on far jumps

.data

about 				db 'Programa isveda kiekvieno failo statistinius duomenis', 13, 10, 9, 'p.exe [ - | dest, file1 [file2] [...] ]', 13, 10, 13, 10, 9, ' / ? - pagalba', 13, 10, '$'
ask_input			db 'Iveskite failo pavadinimus: ', 13, 10, '$'
succ_op 			db ' - sekmingai atidarytas skaitymui', 13, 10, 13, 10, '$'
err_op 				db ' - nepavyko atidaryti skaitymui', 13, 10, '$'
err_dest			db ' - nepavyko atidaryti rasymui', 13, 10, '$'
err_seek 			db 'nepavyko pakeist failo kursoro pozicija', 13, 10, '$'
err_read 			db 'nepavyko skaityti is failo', 13, 10, '$'
	
word_count 			db 'Words:', 9, 9, 9,  9,'$'
count_w 			dw 0
	
char_count 			db 'Characters:', 9, 9, 9,'$'
count_ch 			dw 0
	
char_space_count 	db 'Characters & spaces:', 9, 9, '$'
count_ch_space 		dw 0
	
lower_count 		db 'Lower case:', 9, 9, 9, '$'
count_low 			dw 0
	
upper_count 		db 'Upper case:', 9, 9, 9,'$'
count_up 			dw 0

delimeter			db ' .,;"{}|/\', 3, 4, 26, 9, 10, 13, 0, '$'
endline 			db 13, 10, '$'
string 				db 10 dup(0)
buffer 				db MAX_BUFF dup(0)
char 				db ?
last_char 			db ?

file     			db MAX_BUFF, ?, MAX_BUFF dup(0)
dest     			db 'res.txt$'

fileHandle 			dw ?
destHandle			dw ?

;test_buff				db 'file.txt file1.txt file $'
.code
	
START:
	mov ax, @data
	mov es, ax                   ; es kad galetume naudot stosb funkcija: Store AL at address ES:(E)DI
	
	mov si, 81h                  ; programos paleidimo parametrai rasomi segmente es pradedant 129 (arba 81h) baitu
	
	call skip_spaces
	
	; ar reikia isvesti standartini inputa
	mov al, byte ptr ds:[si]
	cmp al, '-'                ; jei nuskaityta '-'
	jne read
	je 	standart_input
	
standart_input:
	mov ax, @data
	mov ds, ax

	mov ah, 9h
	mov dx, offset ask_input
	int 21h

	mov dx, offset file
	mov ah, 0Ah
	int 21h

	xor bx, bx
	mov bl, file[1]
	mov file[bx + 2], '$'	; pridedam dolleri failo pavadinimo pabaigoje

	mov si, offset file + 2

read:
	;; ar yra parametru
	mov al, byte ptr ds:[si]      ; nuskaityti pirma parametro simboli
	cmp al, 13                   ; jei nera parametru
	je help                      ; tai isvesti pagalba
	;; ar reikia isvesti pagalba
	mov ax, word ptr ds:[si]
	cmp ax, 3F2Fh                ; jei nuskaityta " / ?" - 3F = '?'; 2F = ' / '
	je help                      ; rastas " / ?", vadinasi reikia isvesti pagalba

	lea di, file
	call read_filename
	cmp byte ptr ds:[file], '$'   ; jei nieko nenuskaite
	je help

	push ds si
	mov ax, @data
	mov ds, ax

	;; rasymui
	mov	dx, offset dest		; ikelti i dx dest - failo pavadinima
	mov	ah, 3ch				; isvalo/sukuria faila - komandos kodas
	mov	cx, 0				; normal - no attributes
	int	21h					; INT 21h / AH= 3Ch - create or truncate file.
							;   Jei nebus isvalytas - tai perrasines senaji,
							;   t.y. jei pries tai buves failas ilgesnis - like simboliai isliks.
	jc	err_destination
	mov	ah, 3dh				; atidaro faila - komandos kodas
	mov	al, 1				; rasymui
	int	21h					; INT 21h / AH= 3Dh - open existing file.
	jc	err_destination
	mov	destHandle, ax		; issaugom handle
	
	jmp start_collecting_data

read_more:
	pop si ds
	lea di, file
	call read_filename           ; perkelti is parametro i eilute

	push ds si
	mov ax, @data
	mov ds, ax
	
	cmp byte ptr ds:[file], '$'
	jne start_collecting_data    ; jei buvo kazkas nuskaityta
	jmp _end

start_collecting_data:
	cmp byte ptr ds:[file], '$'
	jne from_source_file         ; jei buvo kazkas nuskaityta
	
	mov fileHandle, 0
	jmp read_more        		; jei ne tai readinam, ar yra dar vienas failas komando eiluteje

from_source_file:
	mov ah, 3Dh                  ; atidaro faila - komandos kodas
	mov dx, offset file          ; failo pavadinimas
	mov al, 0                    ; 0 - reading, 1 - writing, 2 - abu
	int 21h                      ; INT 21h / AH= 3Dh - open existing file
	jc err_open                  ; CF set on error AX = error code.

	mov fileHandle, ax           ; issaugojam filehandle
	
	; file successfully opened
	mov ah, 9h
	int 21h
	call write
	mov dx, offset succ_op
	int 21h
	call write

	; jei failas egzistuoja
	call counter                 ; suskaiciuoti simbolius, zodzius, kiek mazuju, kiek didziuju

	mov bx, fileHandle           ; pabaiga skaitomo failo
	mov ah, 3eh                  ; uzdaryti
	int 21h
	
	jmp read_more

help:
	mov ax, @data
	mov ds, ax
	
	mov dx, offset about
	mov ah, 09h
	int 21h
	
	jmp _end

err_open:
	mov ah, 09h
	mov dx, offset file
	int 21h
	
	mov dx, offset err_op
	int 21h
	
	jmp read_more        ; atidaryti kita skaitoma faila, jei yra

err_destination:
	mov ah, 09h
	mov dx, offset dest
	int 21h

	mov dx, offset err_dest
	int 21h

_end:
	; uzdarom destination file
	mov bx, destHandle           ; pabaiga skaitomo failo
	mov ah, 3eh                  ; uzdaryti
	int 21h

	mov ax, 4c00h
	int 21h
	
	;; PROCEDURES
write proc
	call strlen

	mov ah, 40h
	mov bx, destHandle
	int  21h

	mov ah, 9h
	ret
write ENDP

strlen proc
	;; get string length
	mov di, dx 			; in the di
	mov al, '$' 		; search for dollar
	mov cx, MAX_BUFF 	; maximum buffer size
	repnz scasb 		; search
	sub di, dx 			; substract to get the distance 
	sub di, 1 			; substract 1 to remove dollar sign
	;; cx is the string length without dollar sign
	mov cx, di
	ret
strlen ENDP

skip_spaces PROC near
skip_spaces_loop:
	cmp byte ptr ds:[si], ' '
	jne skip_spaces_end
	inc si
	jmp skip_spaces_loop

skip_spaces_end:
	ret
	skip_spaces ENDP
	
read_filename PROC near
	push ax
	call skip_spaces

read_filename_start:
	cmp byte ptr ds:[si], 13      ; jei nera parametru
	je read_filename_end         ; tai taip, tai baigtas failo vedimas
	cmp byte ptr ds:[si], ' '     ; jei tarpas
	jne read_filename_next       ; tai praleisti visus tarpus, ir sokti prie kito parametro

read_filename_end:
	mov al, '$'                  ; irasyti gale dolleri
	stosb                        ; Store AL at address ES:(E)DI, di = di + 1
	pop ax
	ret

read_filename_next:
	lodsb                        ; uzkrauna kita simboli
	stosb                        ; Store AL at address ES:(E)DI, di = di + 1
	jmp read_filename_start
read_filename ENDP

counter PROC near
	; visi counteriai pradeda nuo nulio
	mov count_ch, 0
	mov count_ch_space, 0
	mov count_low, 0
	mov count_up, 0
	mov count_w, 0

new_buffer:
	mov ah, 3Fh                  ;read file
	mov bx, fileHandle
	mov dx, offset buffer
	mov cx, MAX_BUFF
	int 21h
	jc read_error
	
	mov cx, ax
	cmp ax, 0                    ; jei nenuskaite
	je print                     ; tai print

	mov si, offset buffer
_rep:
	lodsb
	mov char, al
	call compare
	loop _rep

	jmp new_buffer

print:
	; print word count
	mov ah, 9h
	mov dx, offset word_count
	int 21h
	call write
	
	mov ax, count_w
	call _print_number
	
	; print character count
	mov dx, offset char_count
	int 21h
	call write
	
	mov ax, count_ch
	call _print_number
	
	; print character and spaces count
	mov dx, offset char_space_count
	int 21h
	call write
	
	mov ax, count_ch_space
	call _print_number
	
	; print lower case letter count
	mov dx, offset lower_count
	int 21h
	call write
	
	mov ax, count_low
	call _print_number
	
	; print upper case letter count
	mov dx, offset upper_count
	int 21h
	call write
	
	mov ax, count_up
	call _print_number
	
	; display endline
	mov dx, offset endline
	int 21h
	call write
	jmp ending

_print_number:
	; display string
	call print_number
	call write

	; display endline
	mov dx, offset endline
	int 21h
	call write

	jmp _ending

seek_error:
	mov ah, 9h
	mov dx, offset err_seek
	int 21h
	jmp ending

read_error:
	mov ah, 9h
	mov dx, offset err_read
	int 21h

ending:
	ret
	counter ENDP
	
compare proc near
cmp_lower:                    ; jeigu ne mazoji raide
	cmp char, 'a'
	jb cmp_upper                 ; camperinom su didziosiomis
	cmp char, 'z'
	ja cmp_upper
	inc count_low                ; jeigu mazoji incrementinam counter_low

cmp_upper:                    ; jeigu ne didzioji ir ne mazoji
	cmp char, 'A'
	jb cmp_space               ; camperinom ar tai yra zodis
	cmp char, 'Z'
	ja cmp_space
	inc count_up                 ; jeigu mazoji incrementinam counter_up

cmp_space:
	cmp char, ' '                ; jeigu tuscia eilute
	je is_space                  ; incrementinam space count
	jmp is_character

cmp_delimeters:
	push si
	push cx

	mov si, offset delimeter
	mov dx, si
	call strlen
_repeat:
	lodsb
	cmp last_char, al
	je is_delimeter
	loop _repeat

	jmp delim_skip
is_delimeter:
	mov si, offset delimeter
	mov dx, si
	call strlen
__repeat:
	lodsb

	cmp char, al
	je	delim_skip
	loop __repeat	

	pop cx
	pop si
	jmp is_word
delim_skip:
	pop cx
	pop si
	jmp _ending
is_character:
	inc count_ch_space           ; incrementinam kartu su simboliu skaiciu
	inc count_ch                 ; incrementinam simboliu skaiciu
	jmp cmp_delimeters
is_space:
	inc count_ch_space
	jmp cmp_delimeters
is_word:
	inc count_w                  ; incrementinom count_w
_ending:
	mov al, char
	mov last_char, al
	ret
compare ENDP
	
print_number proc
	mov si, offset string + 9    ; nurodyti i paskutini simboli
	mov byte ptr [si], '$'       ; kelti pabaigos simboli
	
	mov bx, 10                   ; dalinti reiksmes is 10

asc2:
	xor dx, dx                   ; isvalyti dx
	div bx                       ; dx bus liekana is ax / bx
	add dx, '0'                  ; prideti 48, kad paruosti simboli isvedimui
	dec si                       ; imam kita simboli (decrementinam pointeri)
	mov [si], dl                 ; padedam skaitmeni
	
	cmp ax, 0                    ; jei skaicius isdalintas
	jz _print                    ; tai einam i pabaiga
	jmp asc2                     ; kitu atveju imam kita skaitmeni
	

_print:
	mov ah, 9h                   ; atspausdinti skaitmenis
	mov dx, si
	int 21h
	ret
print_number ENDP
	
end START
