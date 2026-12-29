// Exercício 21: Decidir sem saltar
//
// O volume vai até 100. Se alguém pedir mais, fica em 100. O x1 tem 130 e
// deveria acabar com 100, e o x2 tem 40 e não deveria mudar.
//
// O csel escolhe entre dois registradores. csel x5, x6, x7, gt quer dizer:
// se a comparação deu maior, x5 = x6; se não, x5 = x7. A condição aqui está
// ao contrário.
//
// Registradores esperados no fim:
//   x1 = 100
//   x2 = 40

.global _start

.text
_start:
    mov x1, #130
    mov x2, #40
    mov x3, #100        // o limite

    cmp x1, x3
    csel x1, x3, x1, gt

    cmp x2, x3
    csel x2, x3, x2, gt

fim:
    mov x0, #0
    mov x8, #93
    svc #0
