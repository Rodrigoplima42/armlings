// Exercício 6: Escrever na tela
//
// Para escrever, o Linux precisa de quatro informações:
//
//   x8: 64, o número de "escrever"
//   x0: 1, que é a tela
//   x1: o endereço do texto
//   x2: quantos bytes escrever
//
// O texto está pronto, na parte .data, e o \n no fim dele é a quebra de
// linha. O adr põe no x1 o endereço dele.
//
// Só que a quantidade de bytes foi contada errado. Em vez de contar no
// dedo, use o nome tamanho, que o montador já calculou.
//
// Saída esperada:
//   Olá, Assembly!

.global _start

.data
texto:
    .ascii "Olá, Assembly!\n"
.equ tamanho, . - texto

.text
_start:
    mov x0, #1
    adr x1, texto
    mov x2, #tamanho
    mov x8, #64
    svc #0

    mov x0, #0
    mov x8, #93
    svc #0
