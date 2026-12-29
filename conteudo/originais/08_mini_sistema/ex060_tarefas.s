// Exercício 60: Duas tarefas ao mesmo tempo
//
// O comando tarefas põe duas funções para rodar juntas. Cada uma fica presa
// em um laço até a outra andar, e nenhuma chama a outra. Quem as faz andar
// é o relógio: cem vezes por segundo, ele interrompe a que estiver rodando
// e passa a vez.
//
// Na hora da interrupção, tudo o que a tarefa precisa para continuar está
// guardado na pilha dela. Então, para trocar de tarefa, basta trocar de
// pilha. A lista pilhas, no x9, tem o lugar de cada uma, e o x11 diz qual
// está rodando, 0 ou 1.
//
// Complete a função trocar: guarde o sp na posição x11 da lista e, depois
// que o x11 muda para a outra, traga de lá o sp dela. O sp não pode ser
// guardado nem lido direto: passe pelo x12.
//
// Entrada do programa:
//   tarefas
//   desligar
//
// Saída esperada:
//   > tarefas
//   primeira: 1
//   segunda: 1
//   primeira: 2
//   segunda: 2
//   primeira: 3
//   segunda: 3
//   > desligar

.global _start

.equ APARELHO, 0x09000000       // o teclado e a tela
.equ ESTADO, 0x18               // a que distância dele está o estado
.equ LIMITE, 60                 // letras em uma linha
.equ DISTRIBUIDOR, 0x08000000   // quem recebe os avisos dos aparelhos
.equ PORTEIRO, 0x08010000       // quem os entrega ao processador
.equ RELOGIO, 27                // o número do aviso do relógio
.equ TUDO, 272                  // bytes para guardar todos os registradores

// Uma macro é um pedaço de texto com nome: o montador o copia onde ela
// aparece.
.macro guarda_tudo
    sub sp, sp, #TUDO
    stp x0, x1, [sp]
    stp x2, x3, [sp, #16]
    stp x4, x5, [sp, #32]
    stp x6, x7, [sp, #48]
    stp x8, x9, [sp, #64]
    stp x10, x11, [sp, #80]
    stp x12, x13, [sp, #96]
    stp x14, x15, [sp, #112]
    stp x16, x17, [sp, #128]
    stp x18, x19, [sp, #144]
    stp x20, x21, [sp, #160]
    stp x22, x23, [sp, #176]
    stp x24, x25, [sp, #192]
    stp x26, x27, [sp, #208]
    stp x28, x29, [sp, #224]
    mrs x0, elr_el1             // onde o programa estava
    mrs x1, spsr_el1            // e em que situação
    stp x30, x0, [sp, #240]
    str x1, [sp, #256]
.endm

.macro recupera_tudo
    ldr x1, [sp, #256]
    ldp x30, x0, [sp, #240]
    msr spsr_el1, x1
    msr elr_el1, x0
    ldp x28, x29, [sp, #224]
    ldp x26, x27, [sp, #208]
    ldp x24, x25, [sp, #192]
    ldp x22, x23, [sp, #176]
    ldp x20, x21, [sp, #160]
    ldp x18, x19, [sp, #144]
    ldp x16, x17, [sp, #128]
    ldp x14, x15, [sp, #112]
    ldp x12, x13, [sp, #96]
    ldp x10, x11, [sp, #80]
    ldp x8, x9, [sp, #64]
    ldp x6, x7, [sp, #48]
    ldp x4, x5, [sp, #32]
    ldp x2, x3, [sp, #16]
    ldp x0, x1, [sp]
    add sp, sp, #TUDO
.endm

.text
_start:
    adr x0, topo_da_pilha
    mov sp, x0
    adr x0, vetores
    msr vbar_el1, x0            // aonde ir quando algo der errado
    isb
    bl ligar_avisos

pedir:
    adr x0, convite
    bl escrever
    adr x0, linha
    bl ler_linha
    adr x0, linha
    bl executar
    b pedir

// Desliga a placa.
desligar:
    mov w0, #0x0008
    movk w0, #0x8400, lsl #16   // o número do pedido
    hvc #0

// Procura na tabela o comando que está no x0 e chama a função dele.
executar:
    stp x19, x30, [sp, #-32]!
    stp x20, x21, [sp, #16]
    mov x20, x0
    mov x21, x0                 // o que vem depois do comando

    ldrb w1, [x20]
    cbz w1, executar_pronto     // só um Enter
    bl separar
    mov x21, x0

    adr x19, tabela
procurar:
    ldr x1, [x19]               // o endereço de um nome
    cbz x1, nao_achei
    mov x0, x20
    bl iguais
    cbnz x0, achei
    add x19, x19, #16           // cada linha da tabela tem dois endereços
    b procurar

achei:
    mov x0, x21
    ldr x1, [x19, #8]
    blr x1
    b executar_pronto
nao_achei:
    adr x0, nao_conheco
    bl escrever
executar_pronto:
    ldp x20, x21, [sp, #16]
    ldp x19, x30, [sp], #32
    ret

// Troca o primeiro espaço por um zero e devolve o endereço do que vem
// depois dele. Se não há nenhum, devolve o do zero que já estava no fim.
separar:
    ldrb w1, [x0]
    cbz w1, separar_pronto
    cmp w1, ' '
    b.eq achei_espaco
    add x0, x0, #1
    b separar
achei_espaco:
    strb wzr, [x0], #1
separar_pronto:
    ret

// Os comandos. Cada um recebe no x0 o endereço do que foi escrito depois do
// nome.

ajuda:
    stp x19, x30, [sp, #-16]!
    adr x19, tabela
ajuda_volta:
    ldr x0, [x19], #16
    cbz x0, ajuda_pronto
    bl escrever
    mov w0, ' '
    bl escrever_letra
    b ajuda_volta
ajuda_pronto:
    mov w0, '\n'
    bl escrever_letra
    ldp x19, x30, [sp], #16
    ret

eco:
    str x30, [sp, #-16]!
    bl escrever
    mov w0, '\n'
    bl escrever_letra
    ldr x30, [sp], #16
    ret

soma:
    stp x19, x30, [sp, #-16]!
    bl ler_numero
    mov x19, x0                 // o primeiro
    add x0, x1, #1              // pula o espaço
    bl ler_numero
    add x0, x0, x19
    bl escrever_numero
    mov w0, '\n'
    bl escrever_letra
    ldp x19, x30, [sp], #16
    ret

// Lê um endereço que não existe, de propósito.
quebrar:
    mov x9, #-16
    ldr x9, [x9]
    ret

espere:
    stp x19, x30, [sp, #-16]!
    bl ler_numero
    mrs x9, cntfrq_el0          // quantas batidas por segundo
    mul x10, x0, x9             // quantas esperar
    mrs x11, cntvct_el0         // a de agora
esperando:
    mrs x12, cntvct_el0
    sub x12, x12, x11
    cmp x12, x10
    b.lo esperando

    mrs x12, cntvct_el0
    sub x12, x12, x11
    udiv x19, x12, x9
    adr x0, passaram
    bl escrever
    mov x0, x19
    bl escrever_numero
    mov w0, '\n'
    bl escrever_letra
    ldp x19, x30, [sp], #16
    ret

alarme:
    str x30, [sp, #-16]!
    bl ler_numero
    mrs x9, cntfrq_el0
    mul x0, x0, x9
    msr cntv_tval_el0, x0       // daqui a quantas batidas avisar
    mov x9, #1
    msr cntv_ctl_el0, x9        // ligado
    ldr x30, [sp], #16
    ret

// Duas tarefas que contam até 3. Cada uma só anda quando a outra já andou,
// e nenhuma chama a outra.
tarefas:
    stp x19, x30, [sp, #-16]!

    // A pilha da segunda começa como se ela tivesse sido interrompida na primeira linha.
    adr x9, topo_da_segunda
    sub x9, x9, #TUDO
    adr x10, segunda_tarefa
    str x10, [x9, #248]         // onde ela estava
    mov x10, #0b0101
    str x10, [x9, #256]         // e em que situação: aceitando avisos
    adr x10, pilhas
    stp xzr, x9, [x10]
    adr x10, qual
    str xzr, [x10]
    adr x10, vez
    str xzr, [x10]
    adr x10, dividindo
    mov x9, #1
    str x9, [x10]
    bl marcar_troca

    mov x19, #1
primeira_tarefa:
    adr x0, texto_primeira
    bl escrever
    mov x0, x19
    bl escrever_numero
    mov w0, '\n'
    bl escrever_letra
    adr x9, vez
    mov x10, #1
    str x10, [x9]               // agora é a vez da segunda
espera_a_segunda:
    ldr x10, [x9]
    cbnz x10, espera_a_segunda
    add x19, x19, #1
    cmp x19, #3
    b.le primeira_tarefa

    msr cntv_ctl_el0, xzr       // acabou: para o relógio
    adr x10, dividindo
    str xzr, [x10]
    ldp x19, x30, [sp], #16
    ret

segunda_tarefa:
    mov x19, #1
segunda_volta:
    adr x9, vez
espera_a_primeira:
    ldr x10, [x9]
    cbz x10, espera_a_primeira
    adr x0, texto_segunda
    bl escrever
    mov x0, x19
    bl escrever_numero
    mov w0, '\n'
    bl escrever_letra
    add x19, x19, #1
    adr x9, vez
    str xzr, [x9]               // devolve a vez
    b segunda_volta

// Pede um aviso do relógio daqui a um centésimo de segundo.
marcar_troca:
    mrs x9, cntfrq_el0
    mov x10, #100
    udiv x9, x9, x10
    msr cntv_tval_el0, x9
    mov x9, #1
    msr cntv_ctl_el0, x9
    ret

// Quando algo dá errado, o processador salta para esta tabela. São 16
// lugares de 128 bytes, um para cada tipo de problema, e só dois deles
// interessam aqui.
.balign 2048
vetores:
    .skip 0x200
    b deu_errado
    .balign 128
    b chegou_aviso
    .skip 0x800 - 0x284

deu_errado:
    guarda_tudo
    adr x0, texto_errado
    bl escrever
    ldr x0, [sp, #248]          // o endereço da instrução que falhou
    add x0, x0, #4
    str x0, [sp, #248]
    recupera_tudo
    eret

// Um aparelho pediu atenção no meio de outra coisa.
chegou_aviso:
    guarda_tudo
    mov x19, #PORTEIRO
    ldr w20, [x19, #0x0C]       // recebe o aviso
    adr x9, dividindo
    ldr x9, [x9]
    cbnz x9, trocar
    msr cntv_ctl_el0, xzr
    str w20, [x19, #0x10]       // avisa que já foi atendido
    adr x0, texto_alarme
    bl escrever
    recupera_tudo
    eret

// Tudo o que a tarefa interrompida precisa está na pilha dela. Então,
// trocar de tarefa é trocar de pilha.
trocar:
    bl marcar_troca
    str w20, [x19, #0x10]
    adr x9, pilhas
    adr x10, qual
    ldr x11, [x10]              // qual das duas estava rodando: 0 ou 1
    // TODO: guarde o sp na posição x11 de pilhas
    eor x11, x11, #1            // a outra
    str x11, [x10]
    // TODO: ponha no sp o que está na posição x11 de pilhas
    recupera_tudo
    eret

// Deixa passar os avisos do relógio.
ligar_avisos:
    mov x9, #DISTRIBUIDOR
    mov w10, #1
    str w10, [x9]
    mov w10, #1 << RELOGIO
    str w10, [x9, #0x100]
    mov x9, #PORTEIRO
    mov w10, #0xFF
    str w10, [x9, #4]           // de qualquer importância
    mov w10, #1
    str w10, [x9]
    msr daifclr, #2             // e o processador passa a aceitar
    ret

// Devolve 1 se os textos que começam no x0 e no x1 são iguais, e 0 se não.
iguais:
    ldrb w2, [x0], #1
    ldrb w3, [x1], #1
    cmp w2, w3
    b.ne diferentes
    cbnz w2, iguais
    mov x0, #1
    ret
diferentes:
    mov x0, #0
    ret

// Transforma em número o texto que começa no x0. Para na primeira coisa que
// não for um algarismo, e devolve no x1 o endereço dela.
ler_numero:
    mov x1, x0
    mov x0, #0
    mov x3, #10
ler_algarismo:
    ldrb w2, [x1]
    sub w2, w2, '0'
    cmp w2, #9
    b.hi ler_numero_pronto
    madd x0, x0, x3, x2
    add x1, x1, #1
    b ler_algarismo
ler_numero_pronto:
    ret

// Escreve o número que está no x0.
escrever_numero:
    stp x29, x30, [sp, #-48]!   // os 32 bytes que sobram são para os algarismos
    add x1, sp, #47
    strb wzr, [x1]
    mov x3, #10
separar_algarismo:
    udiv x2, x0, x3
    msub x4, x2, x3, x0
    add w4, w4, '0'
    strb w4, [x1, #-1]!
    mov x0, x2
    cbnz x0, separar_algarismo
    mov x0, x1
    bl escrever
    ldp x29, x30, [sp], #48
    ret

// Lê uma linha para o lugar que começa no x0, mostrando cada letra. No fim,
// põe um zero.
ler_linha:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x19, x0                 // onde guardar
    mov x20, #0                 // quantas letras já há
proxima_letra:
    bl ler_letra
    cmp w0, '\r'                // o Enter do teclado
    b.eq fim_da_linha
    cmp w0, '\n'                // e o de um arquivo
    b.eq fim_da_linha
    cmp w0, #127                // a tecla de apagar
    b.eq apagar
    cmp x20, #LIMITE
    b.eq proxima_letra
    strb w0, [x19, x20]
    add x20, x20, #1
    bl escrever_letra
    b proxima_letra
apagar:
    cbz x20, proxima_letra
    sub x20, x20, #1
    adr x0, apaga_letra
    bl escrever
    b proxima_letra
fim_da_linha:
    strb wzr, [x19, x20]
    mov w0, '\n'
    bl escrever_letra
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

// Espera uma tecla e a devolve no w0.
ler_letra:
    mov x9, #APARELHO
    ldr w10, [x9, #ESTADO]
    tbnz w10, #4, ler_letra
    ldr w0, [x9]
    ret

// Escreve o texto que começa no x0 e acaba em um zero.
escrever:
    stp x19, x30, [sp, #-16]!
    mov x19, x0
escrever_volta:
    ldrb w0, [x19], #1
    cbz w0, escrever_pronto
    bl escrever_letra
    b escrever_volta
escrever_pronto:
    ldp x19, x30, [sp], #16
    ret

// Escreve a letra que está no w0.
escrever_letra:
    mov x9, #APARELHO
    str w0, [x9]
    ret

.data
apaga_letra:
    .asciz "\b \b"              // volta, cobre com um espaço, volta de novo
convite:
    .asciz "> "
nao_conheco:
    .asciz "Não conheço esse comando.\n"
nome_ajuda:
    .asciz "ajuda"
nome_desligar:
    .asciz "desligar"
nome_eco:
    .asciz "eco"
nome_soma:
    .asciz "soma"
nome_quebrar:
    .asciz "quebrar"
texto_errado:
    .asciz "Algo deu errado, mas continuo aqui.\n"
nome_espere:
    .asciz "espere"
passaram:
    .asciz "Segundos: "
nome_alarme:
    .asciz "alarme"
texto_alarme:
    .asciz "Trim!\n"
nome_tarefas:
    .asciz "tarefas"
texto_primeira:
    .asciz "primeira: "
texto_segunda:
    .asciz "segunda: "

.balign 8
tabela:
    .quad nome_ajuda, ajuda
    .quad nome_eco, eco
    .quad nome_soma, soma
    .quad nome_quebrar, quebrar
    .quad nome_espere, espere
    .quad nome_alarme, alarme
    .quad nome_tarefas, tarefas
    .quad nome_desligar, desligar
    .quad 0

.bss
linha:
    .skip LIMITE + 1
.balign 8
pilhas:                         // onde está a pilha de cada tarefa
    .skip 16
qual:                           // a tarefa que está rodando
    .skip 8
vez:                            // de quem é a vez de escrever
    .skip 8
dividindo:                      // 1 se há duas tarefas
    .skip 8
.balign 16
    .skip 4096                  // a pilha cresce para baixo, a partir do fim
topo_da_pilha:
    .skip 4096
topo_da_segunda:
