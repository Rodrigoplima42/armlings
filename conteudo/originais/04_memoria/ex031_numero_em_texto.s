// Exercício 31: Mostrar um número
//
// A tela só mostra letras. Para escrever 2026, é preciso separar os
// algarismos e transformar cada um na letra dele.
//
// Dividir por 10 dá o último algarismo, no resto. O programa repete isso, e
// vai escrevendo de trás para a frente. Só que o resto é o número 6, e não
// a letra '6'. As letras dos algarismos estão em ordem a partir de '0'.
//
// Transforme o resto, que está no w5, na letra dele.
//
// Saída esperada:
//   2026

.global _start

.bss
texto:
    .skip 20
.equ depois, . - texto

.text
_start:
    mov x2, #2026
    mov x3, #10
    adr x1, texto
    add x1, x1, #depois         // logo depois do fim do lugar reservado
    mov x6, x1
volta:
    udiv x4, x2, x3             // x4 = o que falta
    msub x5, x4, x3, x2         // x5 = o algarismo
    // TODO: transforme o w5 em letra
    strb w5, [x1, #-1]!         // anda 1 para trás e guarda
    mov x2, x4
    cbnz x2, volta

    sub x2, x6, x1              // quantos algarismos foram escritos
    mov x0, #1
    mov x8, #64
    svc #0

    mov x0, #0
    mov x8, #93
    svc #0
