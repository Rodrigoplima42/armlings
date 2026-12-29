// Exercício 79: Estouro de buffer
//
// A função atender reserva 32 bytes na pilha: 16 para um nome e, logo
// depois, o endereço para onde voltar. Mas pede ao Linux até 64 bytes.
//
// Hoje alguém digitou 24 letras. As 16 primeiras couberam, e as outras 8
// caíram em cima do endereço de volta. O ret salta para onde o texto
// mandar. Aqui é um lugar que não existe, e o programa cai. Um atacante
// escolheria melhor.
//
// Peça só o que cabe.
//
// Entrada do programa:
//   AAAAAAAAAAAAAAAABBBBBBBB
//
// Saída esperada:
//   Oi, AAAAAAAAAAAAAAAA

.global _start

.data
oi:
    .ascii "Oi, "

.text
_start:
    bl atender

    mov x0, #0
    mov x8, #93
    svc #0

// Lê um nome e o cumprimenta.
atender:
    sub sp, sp, #32
    str x30, [sp, #16]          // para onde voltar

    mov x0, #0
    mov x1, sp                  // o nome fica nos primeiros 16 bytes
    mov x2, #16
    mov x8, #63                 // ler
    svc #0
    mov x3, x0

    mov x0, #1
    adr x1, oi
    mov x2, #4
    mov x8, #64                 // escrever
    svc #0

    mov x0, #1
    mov x1, sp
    mov x2, x3
    mov x8, #64
    svc #0

    ldr x30, [sp, #16]
    add sp, sp, #32
    ret
