// Exercício 63: De vírgula para inteiro
//
// Um livro custa 19.99, e o programa quer o preço em centavos. A conta
// 19.99 * 100 deveria dar 1999, mas no x1 aparece 1998.
//
// O resultado da multiplicação é 1998.9999999999998, e o fcvtzs
// simplesmente corta o que vem depois da vírgula. O z do nome é de zero:
// ele vai sempre na direção do zero. A versão que arredonda para o mais
// próximo tem um a no lugar do z.
//
// Registradores esperados no fim:
//   x1 = 1999

.global _start

.data
preco:
    .double 19.99
cem:
    .double 100

.text
_start:
    adr x9, preco
    ldp d0, d1, [x9]
    fmul d0, d0, d1
    fcvtas x1, d0

fim:
    mov x0, #0
    mov x8, #93
    svc #0
