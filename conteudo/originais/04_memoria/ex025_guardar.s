// Exercício 25: Guardar na memória
//
// Para guardar existe o str, de store. Ele é a exceção à regra: o
// registrador, que aqui é a origem, continua vindo primeiro, e o endereço,
// que é o destino, vem depois.
//
// O programa deveria trocar os pontos de 1000 para 10. Mas está lendo os
// 1000 da memória em vez de guardar o 10 nela.
//
// Memória esperada no fim:
//   pontos .quad 10
//   vidas .quad 3

.global _start

.data
pontos:
    .quad 1000
vidas:
    .quad 3

.text
_start:
    adr x1, pontos
    mov x2, #10
    ldr x2, [x1]

fim:
    mov x0, #0
    mov x8, #93
    svc #0
