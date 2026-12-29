// Exercício 11: Dividir um negativo
//
// De madrugada fez -17 graus na soma de 5 cidades. A média, no x3, deveria
// dar -3, mas sai um número enorme.
//
// O u de udiv quer dizer unsigned, sem sinal. Para ele, o -17 é um número
// gigante. Existe outra instrução, igual em tudo, que entende o sinal. O s
// é de signed.
//
// Registradores esperados no fim:
//   x3 = -3

.global _start

.text
_start:
    mov x1, #-17
    mov x2, #5
    udiv x3, x1, x2

fim:
    mov x0, #0
    mov x8, #93
    svc #0
