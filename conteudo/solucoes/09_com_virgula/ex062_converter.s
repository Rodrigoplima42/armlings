// Exercício 62: De inteiro para vírgula
//
// Duas notas somam 9, e a média deveria ser 4.5. A soma está no x1, que é
// inteiro, e a divisão é com os d.
//
// O fmov leva os bits do x1 para o d0 do jeito que estão, e lidos como
// número com vírgula eles valem quase zero. Para converter o valor existe o
// scvtf, com a mesma forma. Use-o.
//
// Registradores esperados no fim:
//   d2 = 4.5

.global _start

.text
_start:
    mov x1, #9          // a soma das notas
    scvtf d0, x1
    fmov d1, #2.0
    fdiv d2, d0, d1

fim:
    mov x0, #0
    mov x8, #93
    svc #0
