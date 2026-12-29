// Exercício 66: Quatro contas de uma vez
//
// Os registradores dos números com vírgula têm um nome maior, o v, com 128
// bits. Neles cabem quatro números de 32 bits, lado a lado, e uma instrução
// só faz a conta com os quatro. É o NEON.
//
// O final do nome diz como dividir: .4s são quatro de 32 bits, e .2d são
// dois de 64. As listas têm números de 32, mas o add está com .2d. O que
// sobra na conta de um número vaza para o vizinho. Conserte.
//
// Registradores esperados no fim:
//   v2.4s = 0, 15, 0, 27

.global _start

.data
.balign 16
ontem:
    .word -1, 5, -3, 7
hoje:
    .word 1, 10, 3, 20

.text
_start:
    adr x1, ontem
    adr x2, hoje
    ldr q0, [x1]            // os 128 bits
    ldr q1, [x2]
    add v2.2d, v0.2d, v1.2d

fim:
    mov x0, #0
    mov x8, #93
    svc #0
