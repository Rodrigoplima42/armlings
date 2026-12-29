// Exercício 77: A máquina de senhas
//
// Em um banco, dois atendentes tiram senhas da mesma máquina. Cada senha só
// pode sair uma vez. A função proxima lê o número, soma 1 e devolve o que
// leu, mas às vezes os dois recebem a mesma.
//
// Os ARM mais novos fazem tudo em uma instrução: ldadd x1, x2, [x0] soma o
// x1 no que está na memória e põe no x2 o valor que havia antes, sem que
// ninguém entre no meio.
//
// Troque as três linhas do meio por uma.
//
// O C que usa este arquivo:
//   #include <pthread.h>
//   #include <stdio.h>
//   long proxima(long *maquina);
//   static long maquina, vezes[1000000];
//   static _Atomic int largada;
//   static void *atendente(void *nada) {
//       for (largada++; largada < 2;);      // os dois largam juntos
//       for (int i = 0; i < 500000; i++)
//           __atomic_fetch_add(&vezes[proxima(&maquina)], 1, __ATOMIC_RELAXED);
//       return nada;
//   }
//   int main(void) {
//       pthread_t a, b;
//       pthread_create(&a, 0, atendente, 0);
//       pthread_create(&b, 0, atendente, 0);
//       pthread_join(a, 0);
//       pthread_join(b, 0);
//       int repetidas = 0;
//       for (int i = 0; i < 1000000; i++) repetidas += vezes[i] > 1;
//       printf("senhas repetidas: %d\n", repetidas);
//   }
//
// Saída esperada:
//   senhas repetidas: 0

.global proxima

.text

// Devolve o número que está no endereço x0 e deixa lá o seguinte.
proxima:
    mov x1, #1
    ldr x2, [x0]
    add x3, x2, x1
    str x3, [x0]
    mov x0, x2
    ret
