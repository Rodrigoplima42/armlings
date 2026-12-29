// Exercício 30: Letras maiúsculas
//
// Uma letra minúscula é a maiúscula mais 32. O programa percorre o nome e
// tira 32 de cada byte. As letras ficam certas, mas o espaço também é um
// byte, e estraga.
//
// Só mude o que estiver entre 'a' e 'z'. Se o byte for menor que 'a' ou
// maior que 'z', salte para proxima.
//
// Memória esperada no fim:
//   nome .asciz "ANA PAULA"

.global _start

.data
nome:
    .asciz "ana paula"

.text
_start:
    adr x1, nome
volta:
    ldrb w2, [x1]
    cbz w2, fim
    cmp w2, 'a'
    b.lo proxima
    cmp w2, 'z'
    b.hi proxima
    sub w2, w2, #32
    strb w2, [x1]
proxima:
    add x1, x1, #1
    b volta

fim:
    mov x0, #0
    mov x8, #93
    svc #0
