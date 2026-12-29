// Exercício 2: Registradores
//
// Um registrador é um lugar dentro do próprio processador que guarda um
// número. São 31, e os nomes vão de x0 a x30.
//
// O mov põe um valor em um deles: mov x5, #9 quer dizer "x5 recebe 9". O #
// vem antes dos números. Uma das linhas abaixo está escrita errado.
// Conserte-a.
//
// O rótulo fim: marca o lugar em que os registradores são conferidos.
//
// Registradores esperados no fim:
//   x1 = 7
//   x2 = 42

.global _start

.text
_start:
    mov x1, #7
    mov x2, #42

fim:
    mov x0, #0
    mov x8, #93
    svc #0
