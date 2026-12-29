// Exercício 13: Ligar e inverter bits
//
// No Linux, a permissão de um arquivo é um número de 3 bits: ler vale 4,
// escrever vale 2 e executar vale 1.
//
// O x1 tem 6, que é ler e escrever. O programa quer garantir que dê para
// escrever. Somar 2 estraga tudo, porque esse bit já estava ligado. O orr
// liga um bit sem mexer nos outros, esteja ele como estiver.
//
// O x2 tem 5, que é ler e executar. O eor inverte um bit: use-o para trocar
// só o de executar.
//
// Registradores esperados no fim:
//   x1 = 6
//   x2 = 4

.global _start

.text
_start:
    mov x1, #6
    add x1, x1, #2      // liga o de escrever

    mov x2, #5
    // TODO: inverta o de executar

fim:
    mov x0, #0
    mov x8, #93
    svc #0
