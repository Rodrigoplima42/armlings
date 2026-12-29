// Exercício 1: O menor programa
//
// Este programa faz uma coisa só: sair. Em Assembly, até para isso é
// preciso pedir ao Linux.
//
// O pedido tem três partes: pôr 0 no x0, que diz que deu tudo certo; pôr 93
// no x8, que é o número de "sair"; e chamar o Linux, com a instrução svc
// #0.
//
// As duas primeiras já estão prontas. Escreva a última no lugar do TODO.
//
// O que vem depois de duas barras é um comentário, como este texto.

.global _start

.text
_start:
    mov x0, #0
    mov x8, #93
    // TODO: chame o Linux
