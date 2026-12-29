// Exercício 36: Devolva como encontrou
//
// Os registradores são os mesmos para todo mundo. O programa guardou 100 no
// x19, chamou a função quadrado, e quando voltou o 100 tinha sumido: a
// função usou o x19 como rascunho.
//
// Pelo combinado, quem usa um dos registradores de x19 a x28 precisa
// devolvê-lo como estava. Guarde-o na pilha no começo e recupere-o antes do
// ret.
//
// Registradores esperados no fim:
//   x19 = 100
//   x1 = 49

.global _start

.text
_start:
    mov x19, #100       // ainda vai ser usado depois
    mov x0, #7
    bl quadrado
    mov x1, x0

fim:
    mov x0, #0
    mov x8, #93
    svc #0

// Devolve o número recebido vezes ele mesmo.
quadrado:
    str x19, [sp, #-16]!
    mov x19, x0
    mul x0, x19, x19
    ldr x19, [sp], #16
    ret
