// Exercício 41: Quando dá errado
//
// Abrir um arquivo é a chamada 56. Ela recebe a pasta de onde partir (-100
// é a pasta atual), o endereço do nome, que termina com um zero, e o modo:
// 0 é só para ler. Se deu certo, devolve um número que representa o arquivo
// aberto. Se não, devolve um número negativo.
//
// O arquivo notas.txt não existe, e o programa segue como se nada fosse.
// Logo depois do svc, confira o x0: se for negativo, salte para erro.
//
// Saída esperada:
//   Não achei o arquivo.
//
// Código de saída esperado: 1

.global _start

.data
nome:
    .asciz "notas.txt"
aviso:
    .ascii "Não achei o arquivo.\n"
.equ tamanho_aviso, . - aviso

.text
_start:
    mov x0, #-100               // a pasta atual
    adr x1, nome
    mov x2, #0                  // só para ler
    mov x8, #56                 // abrir
    svc #0
    // TODO: se deu errado, salte para erro

    mov x0, #0
    mov x8, #93
    svc #0

erro:
    mov x0, #1
    adr x1, aviso
    mov x2, #tamanho_aviso
    mov x8, #64
    svc #0

    mov x0, #1                  // algo deu errado
    mov x8, #93
    svc #0
