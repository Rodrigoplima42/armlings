// Exercício 71: O que esta conta faz?
//
// A partir daqui você lê mais do que escreve. A função misterio foi escrita
// em C, e este é o Assembly que o gcc gerou. Não há nenhuma multiplicação
// nela, mas o C tinha uma.
//
// Descubra a conta e faça a função resposta devolver o número que, passado
// para a misterio, dá 102.
//
// Não mude a misterio. A tecla x mostra o que ela faz com o número que você
// escolher.
//
// O C que usa este arquivo:
//   #include <stdio.h>
//   int misterio(int x);
//   int resposta(void);
//   int main(void) { printf("%d\n", misterio(resposta())); }
//
// Saída esperada:
//   102

.global misterio, resposta

.text
misterio:
    add w0, w0, w0, lsl 3
    add w0, w0, 3
    ret

resposta:
    mov w0, #0              // TODO: que número é este?
    ret
