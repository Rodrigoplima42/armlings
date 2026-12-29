// Exercício 78: Um cadeado
//
// Quando são várias coisas para mudar juntas, uma instrução não basta. É
// preciso um cadeado: um número que vale 0 se está livre e 1 se está com
// alguém.
//
// A função pegar lê o cadeado, marca que é seu e devolve. Mas esqueceu de
// olhar se já estava com outro. Se o w1, que é o valor lido, não for zero,
// volte para tenta e leia de novo.
//
// O C que usa este arquivo:
//   #include <pthread.h>
//   #include <stdio.h>
//   void pegar(int *cadeado), soltar(int *cadeado);
//   static int cadeado;
//   static volatile long entradas, saldo;
//   static _Atomic int largada;
//   static void *caixa(void *nada) {
//       for (largada++; largada < 2;);      // os dois largam juntos
//       for (int i = 0; i < 200000; i++) {
//           pegar(&cadeado);
//           entradas = entradas + 1;
//           saldo = saldo + 2;
//           soltar(&cadeado);
//       }
//       return nada;
//   }
//   int main(void) {
//       pthread_t a, b;
//       pthread_create(&a, 0, caixa, 0);
//       pthread_create(&b, 0, caixa, 0);
//       pthread_join(a, 0);
//       pthread_join(b, 0);
//       printf("%ld entradas, saldo %ld\n", entradas, saldo);
//   }
//
// Saída esperada:
//   400000 entradas, saldo 800000

.global pegar, soltar

.text

// Espera o cadeado que está no endereço x0 ficar livre e o fecha.
pegar:
    mov w2, #1
tenta:
    ldaxr w1, [x0]
    // TODO: se já está com alguém, tente de novo
    stxr w3, w2, [x0]
    cbnz w3, tenta
    ret

// Abre o cadeado.
soltar:
    stlr wzr, [x0]
    ret
