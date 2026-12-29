// Exercício 29: Onde o texto acaba
//
// Um jeito comum de marcar o fim de um texto é pôr um byte zero depois
// dele. É o que o .asciz faz, com o z de zero. Para saber o tamanho,
// anda-se byte por byte até achá-lo.
//
// O x2 conta quantos já passaram. A leitura está pronta, com o ldrb, que lê
// um byte só. Complete o laço: se achou o zero, vá para fim; se não, some 1
// ao x2 e volte.
//
// Registradores esperados no fim:
//   x2 = 8

.global _start

.data
texto:
    .asciz "Assembly"

.text
_start:
    adr x1, texto
    mov x2, #0
volta:
    ldrb w3, [x1, x2]
    cbz w3, fim
    add x2, x2, #1
    b volta

fim:
    mov x0, #0
    mov x8, #93
    svc #0
