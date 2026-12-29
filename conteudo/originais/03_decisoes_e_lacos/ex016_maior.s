// Exercício 16: O maior dos dois
//
// O x3 deveria ficar com o maior entre o x1 e o x2. A ideia é começar com o
// primeiro e só trocar pelo segundo se for preciso.
//
// Depois de cmp a, b, estes saltos leem a comparação na ordem em que está
// escrita:
//
//   b.gt   salta se a é maior que b
//   b.lt   salta se a é menor que b
//   b.ge e b.le fazem o mesmo, e também saltam se forem iguais
//
// Registradores esperados no fim:
//   x3 = 42

.global _start

.text
_start:
    mov x1, #15
    mov x2, #42

    mov x3, x1
    cmp x3, x2
    b.lt pronto
    mov x3, x2
pronto:

fim:
    mov x0, #0
    mov x8, #93
    svc #0
