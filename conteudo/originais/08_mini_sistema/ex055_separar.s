// Exercício 55: O que vem depois
//
// O comando eco repete o que for escrito depois dele. Mas a linha chega
// inteira, eco bom dia, e a tabela só conhece eco.
//
// A função separar procura o primeiro espaço e corta o texto ali: com um
// zero no lugar do espaço, a linha vira dois textos, eco e bom dia. Ela
// para em achei_espaco com o x0 em cima do espaço. Complete-a: guarde um
// byte zero ali e faça o x0 andar 1.
//
// O registrador que sempre vale zero, com 32 bits, é o wzr.
//
// Entrada do programa:
//   eco bom dia, placa
//   desligar
//
// Saída esperada:
//   > eco bom dia, placa
//   bom dia, placa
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
    // TODO: ponha o zero no lugar do espaço e devolva o endereço seguinte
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

.balign 8
tabela:
    .quad nome_ajuda, ajuda
    .quad nome_eco, eco
    .quad nome_desligar, desligar
    .quad 0

.bss
linha:
    .skip LIMITE + 1
.balign 16
    .skip 4096                  // a pilha cresce para baixo, a partir do fim
topo_da_pilha:
