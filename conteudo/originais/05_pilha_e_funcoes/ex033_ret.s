// Exercício 33: Ir e voltar
//
// Uma função é um pedaço de código que se chama pelo nome. O bl salta para
// ela, e o ret volta para a linha seguinte à do bl.
//
// A função dobro faz a conta certa, mas não volta: o processador passa da
// última linha dela e o programa cai. Complete-a.
//
// Registradores esperados no fim:
//   x1 = 42

.global _start

.text
_start:
    mov x0, #21
    bl dobro
    mov x1, x0

fim:
    mov x0, #0
    mov x8, #93
    svc #0

// Dobra o que estiver no x0.
dobro:
    add x0, x0, x0
    // TODO: volte para quem chamou
