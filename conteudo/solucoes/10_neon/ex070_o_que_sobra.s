// Exercício 70: O que sobra
//
// A lista agora tem 10 números. De quatro em quatro, são duas voltas, e
// sobram dois. O laço para quando faltam menos de quatro, o w2 fica com a
// soma dos oito primeiros, e o x1, com quantos faltam.
//
// Some os que faltam um por um, com um laço comum. O x3 já está em cima do
// primeiro deles. Cada número tem 4 bytes.
//
// Registradores esperados no fim:
//   x2 = 55

.global _start

.data
.balign 16
lista:
    .word 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
vizinho:
    .word 1000, 2000

.text
_start:
    adr x3, lista
    mov x1, #10             // quantos faltam
    movi v0.4s, #0
quatro:
    cmp x1, #4
    b.lt juntar
    ldr q1, [x3], #16
    add v0.4s, v0.4s, v1.4s
    sub x1, x1, #4
    b quatro
juntar:
    addv s0, v0.4s
    fmov w2, s0
um:
    cbz x1, fim
    ldr w4, [x3], #4
    add w2, w2, w4
    sub x1, x1, #1
    b um

fim:
    mov x0, #0
    mov x8, #93
    svc #0
