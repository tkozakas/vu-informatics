
.model small
.stack 100H
MAX_BUFF = 100
JUMPS ; auto generate inverted condition jmp on far jumps

.data

START:
    LDC 3421
    ST  196
    LDC 3946
    ST  84
    LD  196
    SUB 84


end START
