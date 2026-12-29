// Exercício 51: Esperar uma tecla
//
// Ler do mesmo endereço 0x09000000 traz a última tecla apertada. Mas, se
// ninguém apertou nada, a leitura não espera: traz zero, e o programa
// segue.
//
// O aparelho tem um estado, 0x18 bytes adiante, que já tem o nome ESTADO. O
// bit 4 dele fica ligado enquanto não há tecla nenhuma.
//
// Na função ler_letra, leia o estado para o w10 e, enquanto o bit 4 estiver
// ligado, volte para o começo dela. Há uma instrução que salta conforme um
// bit só: tbnz w5, #2, lugar salta se o bit 2 do w5 não for zero.
//
// Entrada do programa:
//   k
//
// Saída esperada:
//   Aperte uma tecla:
//   Você apertou: k

.global _start

.equ APARELHO, 0x09000000       // o teclado e a tela
.equ ESTADO, 0x18               // a que distância dele está o estado

.text
_start:
    adr x0, topo_da_pilha
    mov sp, x0
    adr x0, pergunta
    bl escrever
    bl ler_letra
    mov w19, w0
    adr x0, resposta
    bl escrever
    mov w0, w19
    bl escrever_letra
    mov w0, '\n'
    bl escrever_letra

// Desliga a placa.
desligar:
    mov w0, #0x0008
    movk w0, #0x8400, lsl #16   // o número do pedido
    hvc #0

// Espera uma tecla e a devolve no w0.
ler_letra:
    mov x9, #APARELHO
    // TODO: leia o estado e volte enquanto o bit 4 estiver ligado
    ldr w0, [x9]
    ret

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
pergunta:
    .asciz "Aperte uma tecla: "
resposta:
    .asciz "\nVocê apertou: "

.bss
.balign 16
    .skip 4096                  // a pilha cresce para baixo, a partir do fim
topo_da_pilha:
