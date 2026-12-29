// Exercício 17: Com sinal ou sem
//
// Fez -5 graus em um dia e 3 no outro. O x3 deveria ficar com a menor
// temperatura, mas está ficando com 3.
//
// Há duas famílias de condições. O lo (abaixo) e o hi (acima) leem os
// números sem sinal, e para eles o -5 é um número gigante. O lt e o gt leem
// com sinal. Use a família certa.
//
// Registradores esperados no fim:
//   x3 = -5

.global _start

.text
_start:
    mov x1, #-5
    mov x2, #3

    mov x3, x1
    cmp x3, x2
    b.lt pronto
    mov x3, x2
pronto:

fim:
    mov x0, #0
    mov x8, #93
    svc #0
