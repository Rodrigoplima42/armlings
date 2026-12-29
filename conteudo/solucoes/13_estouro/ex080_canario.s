// Exercício 80: O canário
//
// Nas minas de carvão, levava-se um canário: se ele passasse mal, havia
// gás, e todos saíam. Um programa pode ter o seu, na pilha, entre os dados
// e o endereço de volta.
//
// Quem copia o texto aqui é a função copiar, que não confere o tamanho. Faz
// de conta que ela veio de uma biblioteca, e você não pode mudá-la. Mas,
// para chegar ao endereço de volta, o texto passa por cima do canário.
//
// O canário certo está na variável canario, sorteado no começo do programa.
// A cópia dele está em [sp, #16]. No lugar do TODO, leia os dois, compare
// e, se forem diferentes, salte para estouro.
//
// O programa recebe dois textos: o primeiro cabe, e o segundo não.
//
// Argumentos do programa:
//   Maria AAAAAAAAAAAAAAAABBBBBBBBCCCCCCCC
//
// Saída esperada:
//   Coube.
//   Estouro! Parei antes do pior.
//
// Código de saída esperado: 1

.global _start

.data
coube:
    .ascii "Coube.\n"
.equ tamanho_coube, . - coube
aviso:
    .ascii "Estouro! Parei antes do pior.\n"
.equ tamanho_aviso, . - aviso

.bss
.balign 8
canario:
    .skip 8

.text
_start:
    ldp x19, x20, [sp, #16]     // os dois textos, depois do nome do programa

    adr x0, canario
    mov x1, #8
    mov x2, #0
    mov x8, #278                // pede 8 bytes sorteados
    svc #0

    mov x0, x19
    bl atender
    mov x0, x20
    bl atender

    mov x0, #0
    mov x8, #93
    svc #0

// Copia o texto do x0 para um lugar de 16 bytes na pilha e avisa que coube.
atender:
    sub sp, sp, #48
    str x30, [sp, #24]          // para onde voltar
    adr x9, canario
    ldr x9, [x9]
    str x9, [sp, #16]           // o canário fica no meio

    mov x1, sp
    bl copiar

    ldr x9, [sp, #16]
    adr x10, canario
    ldr x10, [x10]
    cmp x9, x10
    b.ne estouro

    mov x0, #1
    adr x1, coube
    mov x2, #tamanho_coube
    mov x8, #64
    svc #0

    ldr x30, [sp, #24]
    add sp, sp, #48
    ret

// Copia o texto do x0 para o x1, até o zero. Não sabe quanto cabe lá.
copiar:
    ldrb w2, [x0], #1
    strb w2, [x1], #1
    cbnz w2, copiar
    ret

estouro:
    mov x0, #1
    adr x1, aviso
    mov x2, #tamanho_aviso
    mov x8, #64
    svc #0

    mov x0, #1
    mov x8, #93
    svc #0
