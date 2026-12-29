// Exercício 7: Somar e subtrair
//
// Uma conta no ARM diz três coisas: onde pôr o resultado e os dois valores.
// sub x5, x6, x7 quer dizer x5 = x6 - x7.
//
// Uma compra de 35 reais foi paga com 50. O troco deveria ficar no x3, mas
// está saindo negativo. Conserte a conta.
//
// Registradores esperados no fim:
//   x3 = 15

.global _start

.text
_start:
    mov x1, #50         // o que foi pago
    mov x2, #35         // o preço
    sub x3, x2, x1      // o troco

fim:
    mov x0, #0
    mov x8, #93
    svc #0
