// Exercício 38: Uma função que chama a si mesma
//
// O fatorial de 5 é 5 * 4 * 3 * 2 * 1. Também é 5 vezes o fatorial de 4, e
// é assim que a função faz: ela chama a si mesma com um número menor, até
// chegar a 1.
//
// Cada chamada já guarda o x30 dela. Mas também precisa do seu número
// depois da volta, para multiplicar, e ele estava no x0, que agora tem a
// resposta. Falta guardar o x0 junto com o x30, e recuperá-lo em outro
// registrador, o x1.
//
// Use o stp e o ldp, que trabalham com dois de uma vez.
//
// Registradores esperados no fim:
//   x1 = 120

.global _start

.text
_start:
    mov x0, #5
    bl fatorial
    mov x1, x0

fim:
    mov x0, #0
    mov x8, #93
    svc #0

// Devolve o fatorial do número recebido.
fatorial:
    cmp x0, #1
    b.le um
    stp x0, x30, [sp, #-16]!
    sub x0, x0, #1
    bl fatorial
    ldp x1, x30, [sp], #16
    mul x0, x0, x1          // o fatorial do menor, vezes o seu número
    ret
um:
    mov x0, #1
    ret
