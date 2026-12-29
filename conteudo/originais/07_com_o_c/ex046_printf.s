// Exercício 46: Chamar o C
//
// Agora o contrário: o programa é em Assembly e usa o printf, do C. O nome
// não existe neste arquivo, e quem o acha é o ligador.
//
// Os números inteiros vão nos x, na ordem. Mas os números com vírgula vão
// em outros registradores, que só servem para eles: d0, d1 e assim por
// diante. Cada grupo tem a sua contagem.
//
// O preço está indo no x2, como se fosse um inteiro. Leia-o para o d0, com
// o mesmo ldr.
//
// Saída esperada:
//   2 cafés: R$ 13.50

.global main

.data
formato:
    .asciz "%d cafés: R$ %.2f\n"
.balign 8
preco:
    .double 13.5

.text
main:
    stp x29, x30, [sp, #-16]!

    adrp x0, formato
    add x0, x0, :lo12:formato
    mov x1, #2                  // o %d
    adrp x9, preco
    add x9, x9, :lo12:preco
    ldr x2, [x9]                // o %.2f
    bl printf

    mov x0, #0
    ldp x29, x30, [sp], #16
    ret
