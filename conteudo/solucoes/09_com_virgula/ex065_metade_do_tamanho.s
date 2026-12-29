// Exercício 65: Metade do tamanho
//
// O .single guarda números com vírgula em 4 bytes, o float do C. O s é a
// metade de baixo do d, como o w é do x.
//
// O programa soma quatro notas de 4 bytes, mas lê com o d1, que pega 8 de
// cada vez e mistura duas notas. São dois consertos: leia para o s1 e,
// antes de somar, converta-o para o d1. Quem converte entre os dois
// tamanhos é o fcvt, com o destino primeiro.
//
// Registradores esperados no fim:
//   d0 = 7.5

.global _start

.data
notas:
    .single 8.0, 6.5, 7.0, 8.5

.text
_start:
    adr x1, notas
    mov x2, #4
    fmov d0, xzr            // a soma começa em zero
volta:
    ldr s1, [x1], #4
    fcvt d1, s1
    fadd d0, d0, d1
    subs x2, x2, #1
    b.ne volta

    fmov d2, #4.0
    fdiv d0, d0, d2         // a média

fim:
    mov x0, #0
    mov x8, #93
    svc #0
