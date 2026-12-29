// Exercício 27: Reservar lugar
//
// Para dados que o programa ainda vai calcular, existe a parte .bss. O
// .skip 40 reserva 40 bytes, todos em zero. É o que ocupam 5 números de 8
// bytes.
//
// O laço calcula os quadrados de 1 a 5, mas não guarda nenhum. Guarde o x4
// na posição x3 da lista.
//
// Memória esperada no fim:
//   quadrados .quad 1, 4, 9, 16, 25

.global _start

.bss
quadrados:
    .skip 40

.text
_start:
    adr x1, quadrados
    mov x3, #0
volta:
    add x4, x3, #1
    mul x4, x4, x4
    // TODO: guarde o x4 na lista
    add x3, x3, #1
    cmp x3, #5
    b.lt volta

fim:
    mov x0, #0
    mov x8, #93
    svc #0
