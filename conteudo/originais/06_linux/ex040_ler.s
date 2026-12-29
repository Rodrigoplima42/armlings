// Exercício 40: Ler o que foi digitado
//
// Ler é a chamada 63. Ela recebe de onde ler (0 é o teclado), onde pôr o
// que for lido e quantos bytes cabem. E devolve no x0 quantos bytes vieram
// de verdade.
//
// Este programa repete o que a pessoa digita. Ele tem lugar para 50 bytes,
// e na hora de escrever manda os 50, inclusive os que não foram usados.
// Escreva só a quantidade que foi lida.
//
// Entrada do programa:
//   Ana Clara
//
// Saída esperada:
//   Você digitou: Ana Clara

.global _start

.data
aviso:
    .ascii "Você digitou: "
.equ tamanho_aviso, . - aviso

.bss
texto:
    .skip 50

.text
_start:
    mov x0, #0                  // do teclado
    adr x1, texto
    mov x2, #50
    mov x8, #63                 // ler
    svc #0
    mov x19, #50                // TODO: a quantidade que foi lida

    mov x0, #1
    adr x1, aviso
    mov x2, #tamanho_aviso
    mov x8, #64                 // escrever
    svc #0

    mov x0, #1
    adr x1, texto
    mov x2, x19
    mov x8, #64
    svc #0

    mov x0, #0
    mov x8, #93
    svc #0
