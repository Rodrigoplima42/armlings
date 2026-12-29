// Exercício 35: Uma função que chama outra
//
// O x30 é um só. O programa chamou a função quadruplo, e o x30 guardou a
// volta para o _start. Aí ela chamou a dobro, e o x30 passou a guardar a
// volta para a quadruplo. O endereço do _start se perdeu, e o ret dela fica
// voltando para o mesmo lugar, sem fim.
//
// Quem chama outra função precisa guardar o x30 na pilha antes e
// recuperá-lo antes do ret.
//
// Registradores esperados no fim:
//   x1 = 20

.global _start

.text
_start:
    mov x0, #5
    bl quadruplo
    mov x1, x0

fim:
    mov x0, #0
    mov x8, #93
    svc #0

// Devolve o número vezes 4.
quadruplo:
    // TODO: guarde o x30
    bl dobro
    bl dobro
    // TODO: recupere o x30
    ret

// Devolve o número vezes 2.
dobro:
    add x0, x0, x0
    ret
