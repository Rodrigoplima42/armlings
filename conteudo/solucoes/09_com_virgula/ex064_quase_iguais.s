// Exercício 64: Quase iguais
//
// 0.1 + 0.2 é igual a 0.3? O programa diz que não, no x1, porque a soma dá
// 0.30000000000000004.
//
// Em vez de perguntar se são iguais, pergunte se a diferença é muito
// pequena. O fabd calcula a diferença, já sem o sinal: fabd d4, d2, d3.
// Depois, compare-a com o limite, que está no d5, e troque a condição para
// mi, que é o "menor" dos números com vírgula.
//
// Registradores esperados no fim:
//   x1 = 1

.global _start

.data
numeros:
    .double 0.1, 0.2, 0.3
limite:
    .double 0.000001

.text
_start:
    adr x9, numeros
    ldp d0, d1, [x9]
    ldr d3, [x9, #16]
    adr x9, limite
    ldr d5, [x9]
    fadd d2, d0, d1         // 0.1 + 0.2
    fabd d4, d2, d3
    fcmp d4, d5
    cset x1, mi             // 1 se a diferença é pequena

fim:
    mov x0, #0
    mov x8, #93
    svc #0
