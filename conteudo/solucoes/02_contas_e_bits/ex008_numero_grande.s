// Exercício 8: Um número que não cabe
//
// Uma cidade tem 1234567 habitantes. Mas uma instrução do ARM tem só 32
// bits, e em um mov sobram 16 para o número: o maior é 65535. O montador
// recusa a linha.
//
// A saída é montar o número aos pedaços de 16 bits. O mov põe o de baixo e
// zera o resto. O movk troca só um pedaço, e o lsl #16 diz que é o segundo.
//
// Em hexadecimal fica fácil de cortar, porque 16 bits são 4 algarismos. O
// número é 0x12D687: o pedaço de baixo é 0xD687, e o de cima, 0x12.
//
// Registradores esperados no fim:
//   x1 = 1234567

.global _start

.text
_start:
    mov x1, #0xD687
    movk x1, #0x12, lsl #16

fim:
    mov x0, #0
    mov x8, #93
    svc #0
