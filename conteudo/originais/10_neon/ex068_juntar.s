// Exercício 68: Juntar os quatro
//
// O laço soma uma lista de oito números, de quatro em quatro. No fim, o v0
// tem quatro somas parciais, e não uma. O programa pega só a primeira.
//
// O addv soma os pedaços de um registrador entre si. O destino é um s,
// porque o resultado é um número só: addv s5, v6.4s. Ponha o resultado no
// s0, antes da linha que o copia.
//
// Registradores esperados no fim:
//   x1 = 36

.global _start

.data
.balign 16
lista:
    .word 1, 2, 3, 4, 5, 6, 7, 8

.text
_start:
    adr x2, lista
    mov x3, #2              // duas voltas, de quatro números
    movi v0.4s, #0
volta:
    ldr q1, [x2], #16
    add v0.4s, v0.4s, v1.4s
    subs x3, x3, #1
    b.ne volta

    // TODO: junte os quatro pedaços do v0
    fmov w1, s0             // copia o primeiro pedaço

fim:
    mov x0, #0
    mov x8, #93
    svc #0
