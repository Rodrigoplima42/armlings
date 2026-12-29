// Exercício 69: Contar sem nenhum if
//
// Quantas letras a há em um texto de 16 bytes? O cmeq compara os 16 de uma
// vez. Onde é igual, o pedaço fica com todos os bits ligados, que é -1.
// Onde não é, fica com 0.
//
// Somando os pedaços, sai a quantidade, mas negativa: -7, que em um byte
// aparece como 249. Troque o sinal de cada pedaço do v2 antes de somar. A
// instrução é o neg, que também funciona com os v.16b.
//
// Registradores esperados no fim:
//   x1 = 7

.global _start

.data
.balign 16
texto:
    .ascii "a arara amarela."

.text
_start:
    adr x2, texto
    ldr q0, [x2]
    movi v1.16b, 'a'
    cmeq v2.16b, v0.16b, v1.16b
    // TODO: troque o sinal dos pedaços do v2
    addv b2, v2.16b
    umov w1, v2.b[0]

fim:
    mov x0, #0
    mov x8, #93
    svc #0
