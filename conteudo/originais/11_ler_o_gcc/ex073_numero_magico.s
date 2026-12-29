// Exercício 73: O número mágico
//
// Esta misterio multiplica por 3435973837 e joga fora os 35 bits do fim. O
// C dela era bem mais simples: uma divisão por um número pequeno.
//
// Descubra por quanto ela divide e ponha o número na função dividir, que
// faz a mesma conta do jeito comum. O programa compara as duas com cem
// números diferentes.
//
// O C que usa este arquivo:
//   #include <stdio.h>
//   unsigned misterio(unsigned x), dividir(unsigned x);
//   int main(void) {
//       int iguais = 0;
//       for (unsigned i = 0; i < 100; i++)
//           iguais += misterio(i * 4001) == dividir(i * 4001);
//       printf("%d de 100 iguais\n", iguais);
//   }
//
// Saída esperada:
//   100 de 100 iguais

.global misterio, dividir

.text
misterio:
    mov w1, 52429
    movk w1, 0xcccc, lsl 16     // w1 = 3435973837
    umull x0, w0, w1            // multiplica dois w e guarda os 64 bits
    lsr x0, x0, 35
    ret

dividir:
    mov w1, #1                  // TODO: por quanto?
    udiv w0, w0, w1
    ret
