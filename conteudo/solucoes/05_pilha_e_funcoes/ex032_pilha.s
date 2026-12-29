// Exercício 32: A pilha
//
// A pilha é um lugar para guardar valores por um instante. O sp é o
// endereço do topo dela. Para guardar, tira-se um pouco do sp e escreve-se
// ali. Para recuperar, lê-se e devolve-se o que foi tirado.
//
// O ARM faz uma exigência: o sp precisa ser sempre um múltiplo de 16. O x1
// tem só 8 bytes, e o programa tirou 8. Assim ele cai. Tire e devolva 16,
// mesmo que a metade fique sem uso.
//
// Registradores esperados no fim:
//   x1 = 5
//   x2 = 99

.global _start

.text
_start:
    mov x1, #5
    str x1, [sp, #-16]!     // guarda o x1
    mov x1, #99             // usa o x1 para outra coisa
    mov x2, x1
    ldr x1, [sp], #16       // recupera

fim:
    mov x0, #0
    mov x8, #93
    svc #0
