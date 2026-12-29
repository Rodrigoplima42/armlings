// Exercício 37: Variáveis de uma função
//
// Quando os registradores não bastam, uma função pode reservar um lugar na
// pilha só para ela. Basta diminuir o sp: sub sp, sp, #16 abre espaço para
// dois números de 8 bytes, em [sp] e em [sp, #8].
//
// A função calcula (a + b) * (a - b) e guarda as duas partes ali. Só que
// ela não devolve o lugar no fim. Quem chamou tinha guardado o 77 na pilha,
// e na volta recupera outra coisa.
//
// Devolva o lugar antes do ret.
//
// Registradores esperados no fim:
//   x1 = 84
//   x2 = 77

.global _start

.text
_start:
    mov x2, #77
    str x2, [sp, #-16]!
    mov x0, #10
    mov x1, #4
    bl conta
    mov x1, x0
    ldr x2, [sp], #16

fim:
    mov x0, #0
    mov x8, #93
    svc #0

// Devolve (a + b) * (a - b).
conta:
    sub sp, sp, #16
    add x9, x0, x1
    str x9, [sp]            // a + b
    sub x9, x0, x1
    str x9, [sp, #8]        // a - b
    ldp x9, x10, [sp]
    mul x0, x9, x10
    // TODO: devolva o lugar
    ret
