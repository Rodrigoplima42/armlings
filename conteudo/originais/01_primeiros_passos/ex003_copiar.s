// Exercício 3: Quem recebe vem primeiro
//
// O mov também copia de um registrador para outro. A ordem é sempre a
// mesma: o destino vem primeiro, e a origem depois, como em uma conta: x1 =
// x2.
//
// O x2 tem o valor 42, e o x1 deveria ficar com uma cópia dele. Mas os dois
// terminam com 0. Conserte.
//
// Registradores esperados no fim:
//   x1 = 42
//   x2 = 42

.global _start

.text
_start:
    mov x1, #0
    mov x2, #42
    mov x2, x1

fim:
    mov x0, #0
    mov x8, #93
    svc #0
