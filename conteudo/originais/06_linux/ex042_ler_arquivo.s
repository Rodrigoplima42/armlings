// Exercício 42: Ler um arquivo até o fim
//
// O programa mostra o conteúdo de recado.txt, como o comando cat. O lugar
// reservado tem só 16 bytes, de propósito: um arquivo pode ser maior que a
// memória, então se lê aos pedaços.
//
// Só que ele lê um pedaço e para. Faça dele um laço. Depois de ler, se
// vieram 0 bytes, o arquivo acabou: salte para acabou. Depois de escrever,
// volte para ler.
//
// O arquivo recado.txt:
//   O jantar está na geladeira.
//   Volto depois das dez.
//
// Saída esperada:
//   O jantar está na geladeira.
//   Volto depois das dez.

.global _start

.data
nome:
    .asciz "recado.txt"

.bss
pedaco:
    .skip 16

.text
_start:
    mov x0, #-100
    adr x1, nome
    mov x2, #0                  // só para ler
    mov x8, #56                 // abrir
    svc #0
    mov x19, x0                 // o número do arquivo

ler:
    mov x0, x19
    adr x1, pedaco
    mov x2, #16
    mov x8, #63                 // ler
    svc #0
    // TODO: se acabou, saia do laço

    mov x2, x0                  // só o que foi lido
    mov x0, #1
    adr x1, pedaco
    mov x8, #64                 // escrever
    svc #0
    // TODO: volte para ler mais

acabou:
    mov x0, x19
    mov x8, #57                 // fechar
    svc #0

    mov x0, #0
    mov x8, #93
    svc #0
