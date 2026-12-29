// Exercício 43: Gravar um arquivo
//
// Para gravar, usa-se a mesma chamada de abrir, com outro modo. Cada modo é
// um bit, e eles se juntam com o "ou", que entre dois números o montador
// escreve como |
//
// Com ESCREVER sozinho, o arquivo já precisa existir. Junte os três modos,
// para que ele seja criado se não existir, e esvaziado se já existir.
//
// O arquivo lista.txt no fim:
//   pão
//   leite

.global _start

.equ ESCREVER, 1
.equ CRIAR, 64
.equ ESVAZIAR, 512

.data
nome:
    .asciz "lista.txt"
itens:
    .ascii "pão\nleite\n"
.equ tamanho, . - itens

.text
_start:
    mov x0, #-100
    adr x1, nome
    mov x2, #ESCREVER | CRIAR | ESVAZIAR
    mov x3, #0644               // quem pode ler e escrever
    mov x8, #56                 // abrir
    svc #0
    mov x19, x0

    mov x0, x19
    adr x1, itens
    mov x2, #tamanho
    mov x8, #64                 // escrever
    svc #0

    mov x0, x19
    mov x8, #57                 // fechar
    svc #0

    mov x0, #0
    mov x8, #93
    svc #0
