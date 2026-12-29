// Exercício 22: O algoritmo mais antigo
//
// Há mais de 2300 anos, Euclides descreveu um jeito de achar o maior número
// que divide outros dois sem deixar resto. Para 48 e 36, é 12.
//
// Enquanto o x2 não for zero, repita:
//
//   calcule o resto de x1 dividido por x2
//   o x1 recebe o x2
//   o x2 recebe o resto
//
// O laço já está montado. Falta o que ele faz em cada volta. O resto se
// calcula em duas linhas, como no exercício 10.
//
// Registradores esperados no fim:
//   x1 = 12
//   x2 = 0

.global _start

.text
_start:
    mov x1, #48
    mov x2, #36
volta:
    cbz x2, fim
    udiv x3, x1, x2
    msub x3, x3, x2, x1
    mov x1, x2
    mov x2, x3
    b volta

fim:
    mov x0, #0
    mov x8, #93
    svc #0
