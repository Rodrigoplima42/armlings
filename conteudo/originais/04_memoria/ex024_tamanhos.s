// Exercício 24: Quantos bytes ler
//
// O .word guarda números de 4 bytes. Mas o ldr para um x lê 8, e pega junto
// o que vier depois na memória. Por isso a população está saindo errada.
//
// O tamanho do registrador decide quantos bytes são lidos. Use o que tem 4
// bytes. O resto dele é preenchido com zeros.
//
// Registradores esperados no fim:
//   x2 = 1500000

.global _start

.data
populacao:
    .word 1500000
ano:
    .word 2026

.text
_start:
    adr x1, populacao
    ldr x2, [x1]

fim:
    mov x0, #0
    mov x8, #93
    svc #0
