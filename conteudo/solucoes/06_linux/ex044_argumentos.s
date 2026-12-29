// Exercício 44: O que vem depois do nome
//
// Em ls -l, o -l chega ao programa pela pilha. Quando o _start começa, ela
// está assim:
//
//   [sp]          quantas palavras há, contando o nome do programa
//   [sp, #8]      o endereço do nome do programa
//   [sp, #16]     o endereço da primeira palavra depois dele
//   [sp, #24]     o da segunda, e assim por diante
//
// Este programa deveria dizer oi para quem foi escrito depois do nome dele.
// Mas está pegando o endereço errado.
//
// Argumentos do programa:
//   Maria
//
// Saída esperada:
//   Oi, Maria

.global _start

.data
oi:
    .asciz "Oi, "
linha:
    .asciz "\n"

.text
_start:
    ldr x19, [sp, #16]

    adr x0, oi
    bl mostrar
    mov x0, x19
    bl mostrar
    adr x0, linha
    bl mostrar

    mov x0, #0
    mov x8, #93
    svc #0

// Escreve na tela o texto que começa no x0 e acaba em um zero.
mostrar:
    mov x1, x0
    mov x2, #0
conta:
    ldrb w3, [x1, x2]
    cbz w3, escreve
    add x2, x2, #1
    b conta
escreve:
    mov x0, #1
    mov x8, #64
    svc #0
    ret
