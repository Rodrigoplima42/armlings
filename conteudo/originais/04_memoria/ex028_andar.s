// Exercício 28: Andar pela lista
//
// Outro jeito de percorrer uma lista é fazer o próprio endereço andar. O
// ldr tem duas formas que leem e somam de uma vez, e a diferença está em
// onde fica a soma:
//
//   ldr x4, [x1], #8     lê onde o x1 está, e depois anda 8
//   ldr x4, [x1, #8]!    anda 8, e depois lê
//
// A soma dos três primeiros números deveria dar 60. Do jeito que está, o
// laço pula o primeiro. Use a outra forma.
//
// Registradores esperados no fim:
//   x2 = 60

.global _start

.data
lista:
    .quad 10, 20, 30, 400

.text
_start:
    adr x1, lista
    mov x2, #0
    mov x3, #3          // quantos somar
volta:
    ldr x4, [x1, #8]!
    add x2, x2, x4
    subs x3, x3, #1
    b.ne volta

fim:
    mov x0, #0
    mov x8, #93
    svc #0
