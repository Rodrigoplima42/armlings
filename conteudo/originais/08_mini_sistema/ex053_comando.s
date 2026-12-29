// Exercício 53: Reconhecer um comando
//
// O sistema agora mostra um > e espera. Se a linha for ajuda ou desligar,
// ele obedece. Para saber, compara textos, e um texto não cabe em um cmp: é
// preciso ir letra por letra.
//
// A função iguais já lê uma letra de cada texto e anda. Complete-a, com o
// w2 e o w3:
//
//   se são diferentes, salte para diferentes
//   se são iguais e não são o zero do fim, volte para iguais
//
// Se não saltou em nenhum dos dois, os textos acabaram juntos, e a resposta
// é 1.
//
// Entrada do programa:
//   ajuda
//   ajudar
//   desligar
//
// Saída esperada:
//   > ajuda
//   Comandos: ajuda e desligar
//   > ajudar
//   Não conheço esse comando.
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

// Faz o que a linha que está no x0 pede.
executar:
    stp x19, x30, [sp, #-16]!
    mov x19, x0

    ldrb w1, [x19]
    cbz w1, executar_pronto     // só um Enter

    adr x1, nome_ajuda
    bl iguais
    cbnz x0, mostrar_ajuda

    mov x0, x19
    adr x1, nome_desligar
    bl iguais
    cbnz x0, desligar

    adr x0, nao_conheco
    bl escrever
    b executar_pronto
mostrar_ajuda:
    adr x0, texto_ajuda
    bl escrever
executar_pronto:
    ldp x19, x30, [sp], #16
    ret

// Devolve 1 se os textos que começam no x0 e no x1 são iguais, e 0 se não.
iguais:
    ldrb w2, [x0], #1
    ldrb w3, [x1], #1
    // TODO: se são diferentes, salte para diferentes; se não é o zero do fim, volte
    mov x0, #1
    ret
diferentes:
    mov x0, #0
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
texto_ajuda:
    .asciz "Comandos: ajuda e desligar\n"

.bss
linha:
    .skip LIMITE + 1
.balign 16
    .skip 4096                  // a pilha cresce para baixo, a partir do fim
topo_da_pilha:
