// Exercício 56: De texto para número
//
// O comando soma recebe dois números, mas o que chega são letras. A função
// ler_numero percorre os algarismos, e já transformou cada letra em um
// valor de 0 a 9, no w2.
//
// Falta juntá-los. Quando aparece mais um algarismo, tudo o que veio antes
// vale 10 vezes mais: x0 = x0 * 10 + x2. O x3 já tem 10.
//
// Entrada do programa:
//   soma 12 30
//   soma 1999 27
//   desligar
//
// Saída esperada:
//   > soma 12 30
//   42
//   > soma 1999 27
//   2026
//   > desligar

.global _start

.equ APARELHO, 0x09000000       // o teclado e a tela
.equ ESTADO, 0x18               // a que distância dele está o estado
.equ LIMITE, 60                 // letras em uma linha

.text
_start:
    adr x0, topo_da_pilha
    mov sp, x0

pedir:
    adr x0, convite
    bl escrever
    adr x0, linha
    bl ler_linha
    adr x0, linha
    bl executar
    b pedir

// Desliga a placa.
desligar:
    mov w0, #0x0008
    movk w0, #0x8400, lsl #16   // o número do pedido
    hvc #0

// Procura na tabela o comando que está no x0 e chama a função dele.
executar:
    stp x19, x30, [sp, #-32]!
    stp x20, x21, [sp, #16]
    mov x20, x0
    mov x21, x0                 // o que vem depois do comando

    ldrb w1, [x20]
    cbz w1, executar_pronto     // só um Enter
    bl separar
    mov x21, x0

    adr x19, tabela
procurar:
    ldr x1, [x19]               // o endereço de um nome
    cbz x1, nao_achei
    mov x0, x20
    bl iguais
    cbnz x0, achei
    add x19, x19, #16           // cada linha da tabela tem dois endereços
    b procurar

achei:
    mov x0, x21
    ldr x1, [x19, #8]
    blr x1
    b executar_pronto
nao_achei:
    adr x0, nao_conheco
    bl escrever
executar_pronto:
    ldp x20, x21, [sp, #16]
    ldp x19, x30, [sp], #32
    ret

// Troca o primeiro espaço por um zero e devolve o endereço do que vem
// depois dele. Se não há nenhum, devolve o do zero que já estava no fim.
separar:
    ldrb w1, [x0]
    cbz w1, separar_pronto
    cmp w1, ' '
    b.eq achei_espaco
    add x0, x0, #1
    b separar
achei_espaco:
    strb wzr, [x0], #1
separar_pronto:
    ret

// Os comandos. Cada um recebe no x0 o endereço do que foi escrito depois do
// nome.

ajuda:
    stp x19, x30, [sp, #-16]!
    adr x19, tabela
ajuda_volta:
    ldr x0, [x19], #16
    cbz x0, ajuda_pronto
    bl escrever
    mov w0, ' '
    bl escrever_letra
    b ajuda_volta
ajuda_pronto:
    mov w0, '\n'
    bl escrever_letra
    ldp x19, x30, [sp], #16
    ret

eco:
    str x30, [sp, #-16]!
    bl escrever
    mov w0, '\n'
    bl escrever_letra
    ldr x30, [sp], #16
    ret

soma:
    stp x19, x30, [sp, #-16]!
    bl ler_numero
    mov x19, x0                 // o primeiro
    add x0, x1, #1              // pula o espaço
    bl ler_numero
    add x0, x0, x19
    bl escrever_numero
    mov w0, '\n'
    bl escrever_letra
    ldp x19, x30, [sp], #16
    ret

// Devolve 1 se os textos que começam no x0 e no x1 são iguais, e 0 se não.
iguais:
    ldrb w2, [x0], #1
    ldrb w3, [x1], #1
    cmp w2, w3
    b.ne diferentes
    cbnz w2, iguais
    mov x0, #1
    ret
diferentes:
    mov x0, #0
    ret

// Transforma em número o texto que começa no x0. Para na primeira coisa que
// não for um algarismo, e devolve no x1 o endereço dela.
ler_numero:
    mov x1, x0
    mov x0, #0
    mov x3, #10
ler_algarismo:
    ldrb w2, [x1]
    sub w2, w2, '0'
    cmp w2, #9
    b.hi ler_numero_pronto
    // TODO: x0 = x0 * 10 + x2
    add x1, x1, #1
    b ler_algarismo
ler_numero_pronto:
    ret

// Escreve o número que está no x0.
escrever_numero:
    stp x29, x30, [sp, #-48]!   // os 32 bytes que sobram são para os algarismos
    add x1, sp, #47
    strb wzr, [x1]
    mov x3, #10
separar_algarismo:
    udiv x2, x0, x3
    msub x4, x2, x3, x0
    add w4, w4, '0'
    strb w4, [x1, #-1]!
    mov x0, x2
    cbnz x0, separar_algarismo
    mov x0, x1
    bl escrever
    ldp x29, x30, [sp], #48
    ret

// Lê uma linha para o lugar que começa no x0, mostrando cada letra. No fim,
// põe um zero.
ler_linha:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x19, x0                 // onde guardar
    mov x20, #0                 // quantas letras já há
proxima_letra:
    bl ler_letra
    cmp w0, '\r'                // o Enter do teclado
    b.eq fim_da_linha
    cmp w0, '\n'                // e o de um arquivo
    b.eq fim_da_linha
    cmp w0, #127                // a tecla de apagar
    b.eq apagar
    cmp x20, #LIMITE
    b.eq proxima_letra
    strb w0, [x19, x20]
    add x20, x20, #1
    bl escrever_letra
    b proxima_letra
apagar:
    cbz x20, proxima_letra
    sub x20, x20, #1
    adr x0, apaga_letra
    bl escrever
    b proxima_letra
fim_da_linha:
    strb wzr, [x19, x20]
    mov w0, '\n'
    bl escrever_letra
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// Espera uma tecla e a devolve no w0.
ler_letra:
    mov x9, #APARELHO
    ldr w10, [x9, #ESTADO]
    tbnz w10, #4, ler_letra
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
apaga_letra:
    .asciz "\b \b"              // volta, cobre com um espaço, volta de novo
convite:
    .asciz "> "
nao_conheco:
    .asciz "Não conheço esse comando.\n"
nome_ajuda:
    .asciz "ajuda"
nome_desligar:
    .asciz "desligar"
nome_eco:
    .asciz "eco"
nome_soma:
    .asciz "soma"

.balign 8
tabela:
    .quad nome_ajuda, ajuda
    .quad nome_eco, eco
    .quad nome_soma, soma
    .quad nome_desligar, desligar
    .quad 0

.bss
linha:
    .skip LIMITE + 1
.balign 16
    .skip 4096                  // a pilha cresce para baixo, a partir do fim
topo_da_pilha:
