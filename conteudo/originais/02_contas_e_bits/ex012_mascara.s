// Exercício 12: Ficar só com alguns bits
//
// O and compara dois números bit a bit, e só deixa ligado o que estiver
// ligado nos dois. Com isso dá para apagar o que não interessa: onde o
// segundo tem 1, o bit passa; onde tem 0, ele some.
//
// Deixe no x2 só os 4 últimos bits do x1. O 0b diz que o número está em
// binário.
//
// Registradores esperados no fim:
//   x2 = 0b0110

.global _start

.text
_start:
    mov x1, #0b10110110
    // TODO: x2 recebe só os 4 últimos bits do x1

fim:
    mov x0, #0
    mov x8, #93
    svc #0
