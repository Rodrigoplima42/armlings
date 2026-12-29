// Exercício 5: De 32 para 64 bits
//
// O w2 tem -3, e o x1 deveria receber o mesmo valor, agora com 64 bits. Mas
// copiar a metade de baixo preenche a de cima com zeros, e o -3 vira
// 4294967293.
//
// Para um número com sinal existe o sxtw, que copia o valor e preenche a
// metade de cima do jeito certo. O destino é um x, e a origem, um w. Use-o.
//
// Registradores esperados no fim:
//   x1 = -3

.global _start

.text
_start:
    mov w2, #-3
    sxtw x1, w2

fim:
    mov x0, #0
    mov x8, #93
    svc #0
