// Exercício 34: O que a função recebe
//
// Uma função não sabe quem a chamou, então os dois lados precisam combinar
// onde ficam as coisas. No ARM, o combinado é este:
//
//   x0, x1, x2 ... x7: o que a função recebe, nesta ordem
//   x0: o que ela devolve
//
// A função media segue o combinado. Quem chama, não. Conserte as duas
// linhas antes do bl.
//
// Registradores esperados no fim:
//   x3 = 15

.global _start

.text
_start:
    mov x1, #10
    mov x2, #20
    bl media
    mov x3, x0

fim:
    mov x0, #0
    mov x8, #93
    svc #0

// Devolve a média de dois números.
media:
    add x0, x0, x1
    lsr x0, x0, #1
    ret
