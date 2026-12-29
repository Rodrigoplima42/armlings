// Exercício 10: Dividir, e o que sobra
//
// O udiv divide e joga o resto fora: 17 dividido por 5 dá 3. Não existe uma
// instrução para o resto, então é preciso calculá-lo: 17 menos 3 vezes 5.
//
// O msub faz isso de uma vez. msub x5, x6, x7, x8 quer dizer x5 = x8 - x6 *
// x7. Use-o para deixar o resto no x4.
//
// Registradores esperados no fim:
//   x3 = 3
//   x4 = 2

.global _start

.text
_start:
    mov x1, #17
    mov x2, #5
    udiv x3, x1, x2     // o resultado
    msub x4, x3, x2, x1 // o resto

fim:
    mov x0, #0
    mov x8, #93
    svc #0
