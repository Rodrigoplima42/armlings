// Exercício 9: Multiplicar
//
// São 12 caixas com 30 ovos cada, e o total deveria ficar no x3.
//
// O add aceita um número no fim, mas o mul não: ele só trabalha com
// registradores. Ponha o 30 no x2 antes, e use-o na conta.
//
// Registradores esperados no fim:
//   x3 = 360

.global _start

.text
_start:
    mov x1, #12         // as caixas
    mov x2, #30         // os ovos em cada uma
    mul x3, x1, x2

fim:
    mov x0, #0
    mov x8, #93
    svc #0
