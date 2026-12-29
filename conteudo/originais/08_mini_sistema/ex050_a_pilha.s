// Exercício 50: A pilha é você quem faz
//
// Agora o programa escreve um texto inteiro, com uma função que chama
// outra. Ela guarda o x30 na pilha, como sempre. Só que não existe pilha:
// era o Linux que preparava uma, e aqui o sp começa em zero.
//
// No fim do arquivo há 4096 bytes reservados para ela, e o rótulo
// topo_da_pilha marca o fim deles, porque a pilha cresce para baixo. O
// endereço já está no x0. Ponha-o no sp.
//
// Saída esperada:
//   Olá da placa!

.global _start

.equ APARELHO, 0x09000000       // o teclado e a tela

.text
_start:
    adr x0, topo_da_pilha
    // TODO: faça o sp apontar para lá
    adr x0, ola
    bl escrever

// Desliga a placa.
desligar:
    mov w0, #0x0008
    movk w0, #0x8400, lsl #16   // o número do pedido
    hvc #0

// Escreve o texto que começa no x0 e acaba em um zero.
escrever:
    stp x19, x30, [sp, #-16]!
    mov x19, x0
escrever_volta:
    ldrb w0, [x19], #1
    cbz w0, escrever_pronto
    bl escrever_letra
    b escrever_volta
escrever_pronto:
    ldp x19, x30, [sp], #16
    ret

// Escreve a letra que está no w0.
escrever_letra:
    mov x9, #APARELHO
    str w0, [x9]
    ret

.data
ola:
    .asciz "Olá da placa!\n"

.bss
.balign 16
    .skip 4096                  // a pilha cresce para baixo, a partir do fim
topo_da_pilha:
