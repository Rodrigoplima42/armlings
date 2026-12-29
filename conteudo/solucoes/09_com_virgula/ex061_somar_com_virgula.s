// Exercício 61: Outros registradores
//
// Números com vírgula ficam em registradores só deles, de d0 a d31, e têm
// as suas próprias instruções, que começam com f, de floating point.
//
// Um café de 1.5 e um pão de 2.25 deveriam dar 3.75. O add existe também
// para os d, mas trata os bits como se fossem um número inteiro, e o
// resultado não faz sentido. Troque-o pelo parente certo.
//
// Registradores esperados no fim:
//   d2 = 3.75

.global _start

.text
_start:
    fmov d0, #1.5
    fmov d1, #2.25
    fadd d2, d0, d1

fim:
    mov x0, #0
    mov x8, #93
    svc #0
