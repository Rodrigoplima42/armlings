// Exercício 74: A senha
//
// A função confere recebe um texto e devolve 1 se ele for a senha. Ela não
// guarda a senha em lugar nenhum que se leia direto: só cinco bytes
// embaralhados.
//
// Leia o laço e descubra o que ela faz com cada letra antes de comparar.
// Depois, desfaça a conta e escreva a senha.
//
// A senha tem cinco letras minúsculas, sem acento, e tem a ver com o nome
// deste processador.
//
// O C que usa este arquivo:
//   #include <stdio.h>
//   int confere(const char *texto);
//   extern const char senha[];
//   int main(void) { puts(confere(senha) ? "Senha certa!" : "Senha errada."); }
//
// Saída esperada:
//   Senha certa!

.global confere, senha

.data
senha:
    .asciz "?????"              // TODO: a senha
segredo:
    .byte 0x37, 0x27, 0x34, 0x36, 0x3a

.text
confere:
    mov x1, 0
    mov w5, 85
    adrp x4, segredo
    add x4, x4, :lo12:segredo
.L6:
    ldrb w2, [x0, x1]
    ldrb w3, [x1, x4]
    eor w2, w2, w5
    cmp w3, w2
    bne .L7
    add x1, x1, 1
    cmp x1, 5
    bne .L6
    ldrb w0, [x0, 5]
    cmp w0, 0
    cset w0, eq
.L4:
    ret
.L7:
    mov w0, 0
    b .L4
