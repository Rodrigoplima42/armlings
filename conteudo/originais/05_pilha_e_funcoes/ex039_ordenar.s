// Exercício 39: Ordenar uma lista
//
// A função recebe o endereço de uma lista, no x0, e a quantidade de
// números, no x1. Ela passa pela lista várias vezes. Em cada passada,
// compara os vizinhos, e troca os dois de lugar se estiverem fora de ordem.
//
// A comparação está pronta: o ldp leu os dois vizinhos de uma vez, para o
// x3 e o x4. Falta a troca. Guarde os dois no mesmo lugar, na ordem
// contrária. O x2 tem o endereço do par.
//
// Memória esperada no fim:
//   lista .quad -3, 0, 5, 7, 12

.global _start

.data
lista:
    .quad 7, -3, 12, 0, 5

.text
_start:
    adr x0, lista
    mov x1, #5
    bl ordenar

fim:
    mov x0, #0
    mov x8, #93
    svc #0

// Põe em ordem crescente os x1 números que começam no endereço x0.
ordenar:
    subs x1, x1, #1             // quantos pares de vizinhos conferir
    b.le pronto
    mov x2, x0                  // o endereço do primeiro par
    mov x5, x1                  // quantos faltam nesta passada
par:
    ldp x3, x4, [x2]
    cmp x3, x4
    b.le em_ordem
    // TODO: troque os dois de lugar na lista
em_ordem:
    add x2, x2, #8              // o par seguinte começa no segundo deste
    subs x5, x5, #1
    b.ne par
    b ordenar                   // o maior já está no fim: repete sem ele
pronto:
    ret
