// Exercício 26: Uma lista
//
// Quatro preços, um depois do outro na memória. O endereço de cada um é o
// do primeiro mais uma conta, e o ldr deixa fazer a conta dentro dos
// colchetes: [x1, x3] soma os dois.
//
// O x3 vai de 0 a 3. Mas cada número ocupa 8 bytes, então o segundo não
// está 1 byte adiante, e sim 8. O lsl #3, dentro dos colchetes, multiplica
// o x3 por 8 antes de somar. Use-o para que o x2 fique com a soma.
//
// Registradores esperados no fim:
//   x2 = 80

.global _start

.data
precos:
    .quad 10, 25, 5, 40

.text
_start:
    adr x1, precos
    mov x2, #0
    mov x3, #0
volta:
    ldr x4, [x1, x3, lsl #3]
    add x2, x2, x4
    add x3, x3, #1
    cmp x3, #4
    b.lt volta

fim:
    mov x0, #0
    mov x8, #93
    svc #0
