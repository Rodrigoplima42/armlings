// Exercício 76: Dois ao mesmo tempo
//
// Dois threads, em dois núcleos do processador, somam 1 no mesmo contador,
// 2 milhões de vezes cada um. Deveria dar 4000000, mas dá menos, e um
// número diferente a cada vez.
//
// Ler, somar e guardar são três passos. Se os dois leem o mesmo valor antes
// de alguém guardar, uma das somas se perde.
//
// O ldxr lê e fica de olho no endereço. O stxr só guarda se ninguém mexeu
// ali desde então, e põe no primeiro registrador, um w, 0 se deu certo e 1
// se não. Troque o ldr e o str por eles, e, se não deu certo, volte para
// tenta.
//
// O C que usa este arquivo:
//   #include <pthread.h>
//   #include <stdio.h>
//   void somar(long *contador, long vezes);
//   static long contador;
//   static _Atomic int largada;
//   static void *trabalho(void *nada) {
//       for (largada++; largada < 2;);      // os dois largam juntos
//       somar(&contador, 2000000);
//       return nada;
//   }
//   int main(void) {
//       pthread_t a, b;
//       pthread_create(&a, 0, trabalho, 0);
//       pthread_create(&b, 0, trabalho, 0);
//       pthread_join(a, 0);
//       pthread_join(b, 0);
//       printf("%ld\n", contador);
//   }
//
// Saída esperada:
//   4000000

.global somar

.text

// Soma 1, x1 vezes, no número que está no endereço x0.
somar:
tenta:
    ldxr x2, [x0]
    add x2, x2, #1
    stxr w3, x2, [x0]
    cbnz w3, tenta
    subs x1, x1, #1
    b.ne tenta
    ret
