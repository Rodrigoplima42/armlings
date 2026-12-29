// Exercício 19: Repetir
//
// Um laço é um salto para trás. Este soma 10 + 9 + 8 e assim por diante,
// até 1, e deixa o total no x1. O x2 é o contador: cada volta tira 1 dele,
// e o b.ne volta se a conta não deu zero.
//
// Só que ele faz uma volta só. No ARM, o sub não anota nada nas flags,
// então o b.ne decide pelo que já estava nelas antes. A conta que anota tem
// uma letra a mais no nome: um s no fim.
//
// Registradores esperados no fim:
//   x1 = 55

.global _start

.text
_start:
    mov x1, #0
    mov x2, #10
volta:
    add x1, x1, x2
    subs x2, x2, #1
    b.ne volta

fim:
    mov x0, #0
    mov x8, #93
    svc #0
