// Exercício 75: Uma linha não bate
//
// Este é o C de uma função que soma os números de uma lista que passam de
// um limite:
//
//   long total = 0;
//   for (long i = 0; i < n; i++)
//       if (lista[i] > limite) total += lista[i];
//   return total;
//
// O Assembly abaixo é o que o gcc gerou para ela, com uma linha estragada
// de propósito. Compare os dois e conserte-a. Leia o laço com calma: o x3 é
// onde ele está, e o x4, onde deve parar.
//
// O C que usa este arquivo:
//   #include <stdio.h>
//   long somar(const long *lista, long n, long limite);
//   int main(void) {
//       long lista[] = {5, 80, 12, 100};
//       printf("%ld\n", somar(lista, 4, 10));
//       printf("%ld\n", somar(lista, 2, 0));
//   }
//
// Saída esperada:
//   192
//   85

.global somar

.text
somar:
    cmp x1, 0
    ble .L19
    mov x3, x0
    add x4, x0, x1, lsl 2
    mov x0, 0
    mov x5, 0
.L18:
    ldr x1, [x3], 8
    cmp x1, x2
    csel x1, x1, x5, gt
    add x0, x0, x1
    cmp x3, x4
    bne .L18
.L15:
    ret
.L19:
    mov x0, 0
    b .L15
