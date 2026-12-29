// Exercício 67: O mesmo número para todos
//
// Os quatro preços deveriam triplicar. O 3 está no w1, e precisa aparecer
// nos quatro pedaços do v1. O fmov põe o 3 só no primeiro e zera os outros,
// então três preços viram zero.
//
// Para copiar um registrador para todos os pedaços existe o dup, de
// duplicar. O destino é o v1.4s.
//
// Registradores esperados no fim:
//   v2.4s = 30, 60, 90, 120

.global _start

.data
.balign 16
precos:
    .word 10, 20, 30, 40

.text
_start:
    adr x2, precos
    ldr q0, [x2]
    mov w1, #3
    dup v1.4s, w1
    mul v2.4s, v0.4s, v1.4s

fim:
    mov x0, #0
    mov x8, #93
    svc #0
