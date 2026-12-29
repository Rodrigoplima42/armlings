// Exercício 23: O endereço e o que há nele
//
// Os registradores são só 31. O resto dos dados fica na memória, que é uma
// fila enorme de bytes, cada um com um número: o endereço.
//
// No ARM, chegar a um dado são dois passos. O adr põe no x1 o endereço de
// idade. Depois, o ldr vai até esse endereço e traz o que está lá. Os
// colchetes querem dizer "o que está neste endereço".
//
// O x2 deveria ficar com o valor, mas está recebendo o endereço. Troque o
// mov por um ldr.
//
// Registradores esperados no fim:
//   x2 = 30

.global _start

.data
idade:
    .quad 30

.text
_start:
    adr x1, idade
    ldr x2, [x1]

fim:
    mov x0, #0
    mov x8, #93
    svc #0
