// Exercício 48: Uma função como valor
//
// O nome de uma função é um endereço, e um endereço cabe em um registrador.
// Então dá para passar uma função para outra, e chamá-la com blr seguido do
// registrador.
//
// A função para_cada recebe uma lista, a quantidade e uma função do C, e
// deveria chamá-la para cada número. Ela já guardou os três em
// registradores que o C devolve como estavam. Complete o laço: o número que
// está no endereço x19 vai no x0, e a função a chamar está no x21.
//
// O C que usa este arquivo:
//   #include <stdio.h>
//   void para_cada(const long *lista, long quantos, void (*funcao)(long));
//   static void mostrar(long n) { printf("%ld\n", n); }
//   static void dobro(long n) { printf("o dobro de %ld é %ld\n", n, n * 2); }
//   int main(void) {
//       long lista[] = {5, 8, 13};
//       para_cada(lista, 3, mostrar);
//       para_cada(lista, 2, dobro);
//   }
//
// Saída esperada:
//   5
//   8
//   13
//   o dobro de 5 é 10
//   o dobro de 8 é 16

.global para_cada

.text

// Chama a função para cada um dos números da lista.
para_cada:
    stp x29, x30, [sp, #-48]!   // abre lugar para seis registradores
    stp x19, x20, [sp, #16]
    str x21, [sp, #32]
    mov x19, x0                 // onde está o próximo número
    mov x20, x1                 // quantos faltam
    mov x21, x2                 // a função
volta:
    cbz x20, pronto
    // TODO: chame a função com o número da vez
    add x19, x19, #8
    sub x20, x20, #1
    b volta
pronto:
    ldr x21, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret
