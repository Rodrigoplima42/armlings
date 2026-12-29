// Exercício 72: Uma comparação que vale por duas
//
// A misterio responde 1 para alguns números e 0 para os outros. O C dela
// tinha duas comparações, juntas com &&. O gcc usou uma só.
//
// Descubra o menor e o maior número para os quais ela responde 1, e devolva
// cada um na sua função. O programa testa os dois e também os vizinhos do
// lado de fora, que precisam dar 0.
//
// O C que usa este arquivo:
//   #include <stdio.h>
//   int misterio(int x), menor(void), maior(void);
//   int main(void) {
//       printf("%d %d\n", misterio(menor() - 1), misterio(menor()));
//       printf("%d %d\n", misterio(maior()), misterio(maior() + 1));
//   }
//
// Saída esperada:
//   0 1
//   1 0

.global misterio, menor, maior

.text
misterio:
    sub w0, w0, #10
    cmp w0, 10
    cset w0, ls
    ret

menor:
    mov w0, #0              // TODO
    ret

maior:
    mov w0, #0              // TODO
    ret
