// Exercício 18: Se e senão
//
// Quem tem 18 anos ou mais paga 40, e os outros pagam 20. Aqui a idade é
// 25, mas o preço, no x2, está saindo 20.
//
// O processador não sabe que as duas partes são alternativas. Depois de
// fazer a primeira, ele segue para a linha de baixo e faz a segunda também.
// Falta um salto no fim da primeira parte.
//
// Registradores esperados no fim:
//   x2 = 40

.global _start

.text
_start:
    mov x1, #25         // a idade

    cmp x1, #18
    b.lt crianca
    mov x2, #40
    // TODO: pule a outra parte
crianca:
    mov x2, #20
pronto:

fim:
    mov x0, #0
    mov x8, #93
    svc #0
