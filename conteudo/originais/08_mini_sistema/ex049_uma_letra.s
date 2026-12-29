// Exercício 49: Uma letra, sem Linux
//
// Este programa não roda no Linux. Ele é a única coisa que existe em uma
// placa ARM que acabou de ligar. Não há svc, porque não há ninguém para
// atender.
//
// Para escrever, fala-se direto com o aparelho. O que controla o teclado e
// a tela responde em um endereço, 0x09000000: tudo o que se guarda ali vai
// para a tela, como se fosse uma memória.
//
// O endereço está no x1, e a letra, no w0. Falta guardar uma no outro.
//
// Saída esperada:
//   A

.global _start

.equ APARELHO, 0x09000000       // o teclado e a tela

.text
_start:
    mov x1, #APARELHO
    mov w0, 'A'
    // TODO: guarde o w0 no endereço que está no x1

// Desliga a placa.
desligar:
    mov w0, #0x0008
    movk w0, #0x8400, lsl #16   // o número do pedido
    hvc #0
