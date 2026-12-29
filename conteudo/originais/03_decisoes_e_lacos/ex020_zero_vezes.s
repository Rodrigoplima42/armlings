// Exercício 20: Zero vezes
//
// Cada convidado leva 5 doces, e o x1 deveria ficar com o total. Mas hoje
// não veio ninguém: o x2 começa com 0.
//
// O laço só confere a quantidade depois da primeira volta. Aí o x2 já
// passou do zero e foi para -1, e o programa não termina mais. Confira
// antes de entrar: se não há convidados, vá direto para pronto.
//
// Comparar com zero e saltar é tão comum que há uma instrução só para isso.
// cbz x5, lugar salta para o lugar se o x5 for zero.
//
// Registradores esperados no fim:
//   x1 = 0

.global _start

.text
_start:
    mov x1, #0
    mov x2, #0          // os convidados
    // TODO: se não há convidados, pule o laço
volta:
    add x1, x1, #5
    subs x2, x2, #1
    b.ne volta
pronto:

fim:
    mov x0, #0
    mov x8, #93
    svc #0
