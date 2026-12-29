// Exercício 14: Deslocar bits
//
// Uma cor da tela é um número só, com dois algarismos hexadecimais para
// cada parte: vermelho, verde e azul. Em 0xFF8020, o verde é 0x80.
//
// Para pegar o verde, faltam dois passos: empurrar tudo 8 bits para a
// direita, para o verde chegar ao fim, e apagar o vermelho, que veio junto.
//
// O lsr desloca para a direita, e o lsl, para a esquerda. O código está
// indo para o lado errado.
//
// Registradores esperados no fim:
//   x2 = 0x80

.global _start

.text
_start:
    mov x1, #0x8020
    movk x1, #0xFF, lsl #16     // a cor: 0xFF8020
    lsr x2, x1, #8
    and x2, x2, #0xFF

fim:
    mov x0, #0
    mov x8, #93
    svc #0
