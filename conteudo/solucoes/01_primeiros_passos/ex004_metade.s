// Exercício 4: O inteiro e a metade
//
// O mesmo registrador tem dois nomes. O x1 são os 64 bits dele, e o w1 é só
// a metade de baixo, com 32 bits. Em hexadecimal, 32 bits são 8 algarismos.
//
// O x2 junta dois números: 0x5 na metade de cima e 0x1234 na de baixo. O x1
// deveria ficar só com a de baixo, mas está recebendo tudo. Use os nomes da
// metade.
//
// Registradores esperados no fim:
//   x1 = 0x1234

.global _start

.text
_start:
    mov x2, #0x1234
    movk x2, #0x5, lsl #32      // põe o 5 na metade de cima
    mov w1, w2

fim:
    mov x0, #0
    mov x8, #93
    svc #0
