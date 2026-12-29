// Exercício 15: Comparar e saltar
//
// Não existe if em Assembly. O que existe é saltar uma parte do código, ou
// não. Vai em dois passos: o cmp compara dois valores, e a instrução
// seguinte salta ou segue em frente conforme o resultado.
//
// O programa confere duas senhas. A certa é 1234. O x1 deveria ficar com 1,
// porque a primeira senha está certa, e o x2 com 0, porque a segunda não
// está.
//
// O b.eq salta se os dois são iguais. O b.ne salta se são diferentes. Um
// deles está no lugar do outro, nas duas vezes.
//
// Registradores esperados no fim:
//   x1 = 1
//   x2 = 0

.global _start

.text
_start:
    mov x3, #1234       // a primeira senha
    mov x4, #4321       // a segunda

    mov x1, #0
    cmp x3, #1234
    b.eq errada1
    mov x1, #1
errada1:

    mov x2, #0
    cmp x4, #1234
    b.eq errada2
    mov x2, #1
errada2:

fim:
    mov x0, #0
    mov x8, #93
    svc #0
