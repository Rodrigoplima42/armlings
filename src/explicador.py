"""Explica em português, sem jargão, o que cada erro do montador e cada queda querem dizer."""

import re

from executor import Situacao, sem_comentario
from valores import PARTES

REGISTRADOR = re.compile(r"^(?:[xw]\d+|sp|xzr|wzr|lr|fp)$", re.IGNORECASE)
DO_X64 = re.compile(r"^(?:[re]?[abcd]x|[re]?(?:si|di|bp|sp)|r\d+[dwb]?|[abcd]l)$", re.IGNORECASE)
COM_TRES = ("add", "sub", "mul", "udiv", "sdiv", "and", "orr", "eor", "lsl", "lsr", "asr", "adds", "subs", "fadd", "fsub", "fmul", "fdiv")
# Quem já viu Assembly de Intel tenta estas.
VIZINHAS = {
    "syscall": "svc #0", "jmp": "b", "je": "b.eq", "jne": "b.ne", "jg": "b.gt", "jl": "b.lt", "jz": "b.eq", "jnz": "b.ne",
    "call": "bl", "push": "str, com [sp, #-16]!", "pop": "ldr, com [sp], #16", "inc": "add, com #1", "dec": "sub, com #1",
    "lea": "adr", "xor": "eor", "or": "orr", "shl": "lsl", "shr": "lsr", "not": "mvn", "imul": "mul", "div": "udiv ou sdiv",
    "movzx": "uxtb ou ldrb", "movsx": "sxtw ou ldrsb", "test": "tst",
}  # fmt: skip


DO_SISTEMA = re.compile(r"_el[0-3]$", re.IGNORECASE)
MOV_E_MEMORIA = """
O mov não mexe na memória: ele só copia de um registrador para outro, ou põe um número em um deles. Para ler
da memória existe o ldr, e para guardar nela, o str.
"""


def explicar(resultado):
    """A explicação do erro, ou None se não houver uma."""
    match resultado.situacao:
        case Situacao.NAO_MONTA:
            return _explicar_erro(resultado.erros[0])
        case Situacao.CAIU:
            return QUEDAS.get(resultado.erro.codigo, "").strip() or None
        case Situacao.PASSOU:
            return None
    if resultado.na_placa and resultado.situacao is Situacao.NAO_TERMINA:
        return (SEM_DESLIGAR if resultado.erro else SEM_PARAR).strip()
    if resultado.na_placa and resultado.situacao is Situacao.SAIDA_DIFERENTE:
        return OUTRA_TELA.strip()
    if resultado.com_c and resultado.situacao is Situacao.SAIDA_DIFERENTE:
        return SAIDA_DO_C.strip()
    return OUTRAS[resultado.situacao].strip()


def _explicar_erro(erro):
    codigo = sem_comentario(erro.trecho)
    if ";" in codigo and '"' not in codigo:
        return "Aqui, um comentário começa com duas barras: // assim. O ponto e vírgula separa duas instruções."
    if erro.trecho.count('"') < 2 and re.search(r"characters following instruction", erro.mensagem) and re.search(r"[#@]\s*[^\W\d]", codigo):
        return "Aqui, um comentário começa com duas barras: // assim."
    codigo = re.sub(r"^\s*[\w.$]+:", "", codigo)
    instrucao, _, operandos = codigo.strip().partition(" ")
    instrucao = instrucao.lower()
    operandos = [parte.strip() for parte in re.split(r",(?![^\[]*\])", operandos) if parte.strip()]
    for padrao, explicacao in MENSAGENS:
        if achado := re.search(padrao, erro.mensagem):
            texto = explicacao(achado, instrucao, operandos) if callable(explicacao) else explicacao
            if texto:
                return texto.strip()
    return None


def _desconhecida(achado, instrucao, _):
    palavra = achado[1].lower()
    if palavra in VIZINHAS:
        return f"O {palavra} é do Assembly de Intel e AMD. No ARM, o que faz isso é {VIZINHAS[palavra]}."
    if palavra.startswith("b."):
        return """
Depois de b. vai uma condição de duas letras: eq (igual), ne (diferente), gt (maior), ge (maior ou igual),
lt (menor) ou le (menor ou igual). Sem sinal, são hi, hs, lo e ls.
"""
    return f"Não existe a instrução {palavra}. Confira as letras."


def _falta_virgula(achado, instrucao, operandos):
    if operandos and " " in operandos[-1] and not operandos[-1].startswith("["):
        return "Falta uma vírgula. Ela separa cada parte da linha, como em mov x1, #7"
    if instrucao in COM_TRES and len(operandos) == 2:
        return f"""
O {instrucao} precisa de três partes: onde pôr o resultado e os dois valores da conta. Para mudar o próprio
registrador, repita o nome dele: {instrucao} {operandos[0]}, {operandos[0]}, {operandos[1]}
"""
    if instrucao in ("msub", "madd"):
        return f"O {instrucao} precisa de quatro registradores: o destino, os dois que se multiplicam e o da outra conta."
    if instrucao.startswith("cs") or instrucao == "cset":
        return f"O {instrucao} termina com uma condição, como gt, lt, eq ou ne, depois de mais uma vírgula."
    if instrucao in ("cbz", "cbnz"):
        return f"O {instrucao} precisa do registrador e do lugar para onde saltar, separados por vírgula."
    return "Está faltando uma parte nesta linha, ou a vírgula que separa uma da outra."


def _simbolo_como_numero(achado, instrucao, operandos):
    nome = achado[1].lower()
    if instrucao == "mov" and any("[" in operando for operando in operandos):
        return MOV_E_MEMORIA
    if DO_X64.match(nome):
        return f"O {nome} é um registrador dos processadores Intel e AMD. No ARM, eles vão de x0 a x30."
    if re.match(r"^[xw]\d+$", nome):
        return f"Não existe o registrador {achado[1]}. Eles vão de x0 a x30, e de w0 a w30."
    return f"""
Nada neste arquivo se chama {achado[1]}. Se era um registrador, confira as letras: x ou w, e um número até 30.
"""


def _pediu_registrador(_, instrucao, operandos):
    for operando in operandos:
        if DO_X64.match(operando) and operando.lower() not in PARTES or re.match(r"^[xw]\d+$", operando, re.IGNORECASE) and operando.lower() not in PARTES:
            return _simbolo_como_numero(re.match(r"(.*)", operando), "", [])
    if instrucao in ("msr", "mrs") or any(DO_SISTEMA.search(operando) for operando in operandos):
        return """
O msr copia de um registrador comum para um do sistema, e o mrs, de um do sistema para um comum. O destino vem primeiro
nos dois, e um número não pode ir direto.
"""
    if instrucao == "mov" and any("[" in operando for operando in operandos):
        return MOV_E_MEMORIA
    if instrucao in ("stxr", "stlxr") and len(operandos) == 2:
        return f"O {instrucao} precisa de três partes: um w para a resposta, o que guardar e o endereço, como em {instrucao} w9, x5, [x6]"
    if any("[" in operando for operando in operandos) and not instrucao.startswith(("ld", "st")):
        return """
No ARM, uma conta nunca mexe direto na memória. São três passos: ler para um registrador, com o ldr, fazer a
conta nele, e guardar de volta, com o str.
"""
    if instrucao.startswith(("ld", "st")) and operandos and operandos[0].startswith("["):
        return f"""
No {instrucao}, o registrador vem sempre primeiro, e o endereço, entre colchetes, depois. É assim tanto para ler
quanto para guardar.
"""
    if instrucao.startswith("st") and operandos and operandos[0].startswith("#"):
        return "O str só guarda o que está em um registrador. Ponha o número em um deles antes, com um mov."
    if instrucao in ("mul", "udiv", "sdiv", "msub", "madd"):
        return f"""
O {instrucao} só trabalha com registradores. Ponha o número em um deles antes, com um mov, e use-o aqui.
"""
    if instrucao in COM_TRES and len(operandos) == 2:
        return _falta_virgula(None, instrucao, operandos)
    if operandos and operandos[0].startswith("#"):
        return "O primeiro lugar é o destino, onde o resultado fica, e um número não pode guardar nada."
    if instrucao in ("blr", "br"):
        return f"O {instrucao} salta para o endereço que está em um registrador. Para saltar para um nome, use bl ou b."
    if instrucao in ("cbz", "cbnz"):
        return f"O {instrucao} precisa do registrador primeiro, e depois do lugar para onde saltar."
    return "Nesta posição só cabe um registrador, como x0 ou w0, e o que está lá é outra coisa."


def _pediu_vetor(_, instrucao, operandos):
    if instrucao in COM_TRES and len(operandos) == 2:
        return _falta_virgula(None, instrucao, operandos)
    if instrucao == "mov":
        return """
O mov não leva um x ou um w para um registrador de vírgula. Quem copia os bits para um d ou um s é o fmov, e quem copia
o mesmo número para todos os pedaços de um v é o dup.
"""
    return """
Nesta posição vai um registrador d, s ou v, e não um x nem um w. Para copiar os bits de um para o outro existe o
fmov, e para converter um inteiro em número com vírgula, o scvtf.
"""


def _tipo_errado(_, instrucao, operandos):
    if "sp" in map(str.lower, operandos):
        return f"""
O {instrucao} não aceita o sp. Ele só entra em mov, add e sub, e dentro dos colchetes. Para guardá-lo ou lê-lo da
memória, passe por outro registrador.
"""
    if instrucao.startswith(("f", "scvtf", "ucvtf")):
        return """
O tipo do registrador não serve aqui. Os x e os w guardam inteiros, e os d e os s, números com vírgula. As
instruções que começam com f fazem contas com os segundos, e o scvtf escreve em um deles.
"""
    return "Esta instrução não trabalha com esse tipo de registrador. Compare com as outras linhas que a usam."


def _tamanhos(_, instrucao, operandos):
    if instrucao in ("ldrb", "strb", "ldrh", "strh"):
        return f"O {instrucao} trabalha com o w, a metade de 32 bits do registrador: w1 no lugar de x1."
    if instrucao in ("sxtw", "sxtb", "uxtb", "sxth", "uxth"):
        return f"O {instrucao} lê de um w e, para aumentar para 64 bits, escreve em um x: sxtw x1, w2"
    if instrucao in ("stxr", "stlxr"):
        return f"O primeiro registrador do {instrucao} é a resposta, se deu certo ou não, e tem que ser um w."
    if instrucao == "adr":
        return "Um endereço tem 64 bits, então o destino tem que ser um x."
    if any(re.match(r"v\d+\.", operando) for operando in operandos) and any(re.match(r"[xw]\d+$", o) for o in operandos):
        return "Um pedaço s tem 32 bits, como um w, e um pedaço d tem 64, como um x. Os menores também usam o w."
    if any(re.match(r"v\d+\.", operando) for operando in operandos):
        return "Os pedaços não combinam. Todos os registradores v da linha precisam do mesmo final, como .4s"
    if instrucao.startswith("f"):
        return "Os tamanhos não combinam: o d tem 64 bits e o s tem 32. Os registradores da linha precisam ser iguais."
    return """
Os tamanhos não combinam. O x é o registrador inteiro, de 64 bits, e o w é a metade dele, de 32. Na mesma
conta, use só x ou só w.
"""


def _nao_ligou(achado, instrucao, operandos):
    nome = achado[1]
    if DO_SISTEMA.search(nome):
        return f"O {nome} é um registrador do sistema, e não um lugar da memória. Quem o lê é o mrs."
    if nome.lower() in PARTES or REGISTRADOR.match(nome):
        if instrucao == "bl" or instrucao == "b" or instrucao.startswith("b."):
            return f"O {instrucao} salta para um nome. Para saltar para o endereço que está em um registrador, use blr."
        return f"""
O endereço vai entre colchetes: [{nome}]. Sem eles, o montador pensa que {nome} é o nome de um lugar.
"""
    return f"""
O nome {nome} foi usado, mas não existe em lugar nenhum. Confira se ele está escrito igual nos dois lugares, e se
o rótulo tem : no fim. Se ele deveria ser visto de outro arquivo, falta o .global {nome}
"""


def _fora_do_limite(_, instrucao, __):
    if instrucao in ("and", "orr", "eor", "ands", "tst"):
        return f"""
O {instrucao} não aceita qualquer número direto: só os que têm os bits ligados em sequência, como 0b1110. Ponha o
número em um registrador, com um mov, e use-o aqui.
"""
    if instrucao in ("lsl", "lsr", "asr", "ror"):
        return "Um registrador x tem 64 bits, então só dá para deslocar de 0 a 63. Em um w, de 0 a 31."
    if instrucao == "movk":
        return "O movk troca só 16 bits por vez, e neles o maior número é 65535, ou 0xFFFF."
    if instrucao.startswith(("ld", "st")):
        return "A distância dentro dos colchetes é grande demais. Faça a conta antes, com um add."
    return """
O número não cabe na instrução. Toda instrução do ARM tem 32 bits, e em um add, sub ou cmp sobram 12 para o
número: até 4095. Um maior vai primeiro para um registrador, com um mov.
"""


# O trecho da mensagem e a explicação. Vale a primeira linha que combinar.
MENSAGENS = [
    (r"unterminated string|end of file in string|missing closing", "Um texto foi aberto com aspas e a linha acabou sem fechá-las."),
    (r"unknown pseudo-op: `(.+?)'", lambda achado, *_: f"""
Não existe {achado[1]}. Do que começa com ponto, este curso usa .text, .data e .bss para as partes do programa, .global
para anunciar um nome, e .byte, .hword, .word, .quad, .ascii, .asciz e .skip para os dados.
"""),
    (r"unknown mnemonic `(.+?)'", _desconhecida),
    (r"missing immediate expression", "O svc precisa de um número depois dele, e no Linux é sempre zero: svc #0"),
    (r"missing extend operator", _tamanhos),
    (r"operand mismatch", _tamanhos),
    (r"cannot be moved by a single instruction", """
Toda instrução do ARM tem 32 bits, e o número precisa caber dentro dela. Em um mov sobram 16 bits para ele. Um
número maior é montado aos pedaços: o mov põe os 16 de baixo, e o movk troca os outros sem mexer no resto.
"""),
    (r"undefined symbol (\S+) used as an immediate", _simbolo_como_numero),
    (r"invalid condition", "No fim vai uma condição de duas letras, como eq, ne, gt, ge, lt ou le."),
    (r"comma expected", _falta_virgula),
    (r"expected a 64-bit base register", "Um endereço tem 64 bits, então dentro dos colchetes vai um x, e não um w."),
    (r"'?\]'? expected", """
Os colchetes não fecham onde deviam. Dentro deles, as partes são separadas por vírgula, sem + nem *: [x0, #8] para
somar 8, e [x0, x2, lsl #3] para somar o x2 vezes 8.
"""),
    (r"invalid shift amount", """
Dentro dos colchetes, o lsl só pode multiplicar pelo tamanho do que está sendo lido: lsl #3 para um x, que tem 8
bytes, e lsl #2 para um w, que tem 4.
"""),
    (r"shift expression expected", "Depois do segundo registrador, dentro dos colchetes, só pode vir um lsl: [x0, x2, lsl #3]"),
    (r"must be a multiple of 16", "O movk troca um dos quatro pedaços de 16 bits, então o lsl é de 0, 16, 32 ou 48."),
    (r"invalid addressing mode", "O endereço vai entre colchetes: [x0]. É o que diz que x0 é um lugar da memória, e não um valor."),
    (r"immediate (?:value )?out of range|out of range", _fora_do_limite),
    (r"expected an integer register or Advanced SIMD", "O dup copia o que está em um registrador. Para um número direto, existe o movi."),
    (r"expected a(?:n Advanced)? (?:scalar )?SIMD", _pediu_vetor),
    (r"expected a(?:n)? .*register", _pediu_registrador),
    (r"unexpected register type", _tipo_errado),
    (r"invalid floating-point constant", """
O fmov só aceita alguns números, como 1.0, 0.5 ou 10.0. Os outros são guardados na parte .data, com .double, e
lidos com o ldr.
"""),
    (r"invalid address", "Falta dizer o lugar: um nome que exista no arquivo."),
    (r"element size|bad size|invalid use of vector register", """
Um v precisa dizer em quantos pedaços se divide e o tamanho de cada um: v0.4s são 4 números de 32 bits, v0.2d são 2
de 64, e v0.16b são 16 bytes.
"""),
    (r"[`'](.+?)' is already defined", lambda achado, *_: f"O nome {achado[1]} foi usado em dois lugares. Troque um deles."),
    (r"truncated to", "O número não cabe: em um .byte vai até 255, em um .hword até 65535 e em um .word até uns 4 bilhões."),
    (r"unpredictable", "Assim, o resultado depende do processador. Os registradores da linha não podem se repetir."),
    (r"bad expression", "O montador esperava aqui um número, um registrador ou um nome. O = na frente só vale no ldr."),
    (r"characters following instruction", """
Sobrou alguma coisa no fim desta linha. Pode ser uma parte a mais do que a instrução aceita, uma vírgula que falta
ou um comentário sem as duas barras antes.
"""),
    (r"cannot find entry symbol", """
O Linux procura o rótulo _start para saber por onde começar, e não achou. Ele precisa existir no código, como
_start: e ser anunciado no começo do arquivo, com .global _start
"""),
    (r"undefined reference to '(.+)'", _nao_ligou),
    (r"relocation truncated", """
O nome não cabe nesta instrução. Um mov não serve para pegar o endereço de um lugar: quem faz isso é o adr.
"""),
    (r"nenhuma instrução", """
O arquivo só tem rótulos, dados ou comentários, e o processador não tem o que executar. Escreva as instruções depois do
rótulo, na parte .text. Para recomeçar do original, use ./armlings recomecar e o número do exercício.
"""),
    (r".", "O montador não entendeu esta linha. Compare-a com as outras do arquivo que usam a mesma instrução."),
]  # fmt: skip

QUEDAS = {
    "passou_do_fim": """
O processador não sabe onde o seu programa acaba: ele só vai para a próxima instrução. Aqui ele passou da última
e tentou executar o que havia depois. Todo programa precisa pedir para sair, e toda função precisa de um ret.
""",
    "salto_perdido": """
O programa foi parar em um lugar que não tem código. Em geral foi um ret: ele volta para o endereço que está no
x30, e lá havia outra coisa. Isso acontece quando a função não devolve o x30 que guardou na pilha, quando algo
passou por cima dele, ou quando se usa ret no _start, que ninguém chamou.
""",
    "instrucao": """
O processador encontrou 4 bytes que não são uma instrução dele. Costuma acontecer quando o programa vai parar no
meio dos dados.
""",
    "parada": "O brk é a instrução que um depurador usa para parar o programa. Fora de um, ela o derruba.",
    "endereco_pequeno": """
Entre colchetes vai um endereço, e o que havia ali era um número pequeno demais para ser um. Em geral, o
registrador estava com um valor, e não com o endereço dele, ou ninguém pôs nada nele ainda.
""",
    "endereco_errado": """
Este pedaço da memória não pertence ao programa. Confira a conta que chega ao endereço: um laço que não para na
hora certa, um registrador que mudou no caminho, ou a multiplicação pelo tamanho errado.
""",
    "endereco_impossivel": """
O que havia no registrador nem sequer é um endereço possível. Ele deve ter ficado com um valor de outra coisa,
como letras ou o resultado de uma conta.
""",
    "escreveu_no_codigo": """
O destino do str era o endereço de uma instrução. O Linux não deixa um programa mudar o próprio código. Os dados
que mudam ficam na parte .data ou na .bss.
""",
    "so_leitura": "Este lugar pode ser lido, mas não mudado. Os dados que mudam ficam na parte .data ou na .bss.",
    "pilha_acabou": """
A pilha tem um tamanho, uns 8 MB, e ele acabou. Quase sempre é uma função que chama a si mesma sem nunca chegar ao
caso em que para, ou um laço que guarda na pilha e nunca tira.
""",
    "desalinhada": """
O sp precisa ser sempre um múltiplo de 16, mesmo que você só queira guardar 8 bytes. Se não for, o processador
derruba o programa na primeira vez que alguém usa a pilha. Por isso se tira 16 dele, e não 8, e se aproveita para
guardar dois registradores de uma vez, com o stp.
""",
    "dentro_do_c": """
A queda foi dentro de uma função do C, mas a causa costuma ser o que ela recebeu. Confira os registradores antes do
bl: x0, x1, x2 e assim por diante, até o x7. Um texto vai como endereço. Se foi o C que chamou a sua função, confira
o que ela devolveu no x0.
""",
    "threads": """
Com dois threads não dá para dizer em que linha foi. O que costuma derrubar é a função devolver um número sem sentido,
que o C usa como posição em uma lista, ou usar como endereço um registrador que não é um. Confira o papel de cada
registrador nas linhas que você mudou.
""",
    "chamada": """
O número da chamada vai no x8, e o que estava lá não era o de nenhuma que o curso usa. As mais comuns são 63 para
ler, 64 para escrever e 93 para sair. Os números do Assembly de Intel são outros.
""",
    "sinal": "O Linux encerrou o programa por causa de algo que ele não podia fazer.",
    "sem_linux": """
Nesta parte do curso o programa roda sozinho na placa. Não existe ninguém do outro lado do svc: escrever, ler e
desligar são feitos direto com os aparelhos dela.
""",
    "endereco_da_placa": """
Na placa, cada aparelho responde em um endereço, e a memória começa em 0x40000000. Neste não há nada. Confira o
número, ou se o registrador já tinha recebido o endereço quando a linha rodou.
""",
    "endereco_torto": """
Nesta placa, por enquanto, um número só pode ser lido de um endereço múltiplo do tamanho dele: 8 para um x, 4 para
um w. Se antes dele houver um texto na parte .data, ponha um .balign 8 no meio.
""",
}

OUTRAS = {
    Situacao.NAO_CHEGOU: """
Os valores são conferidos quando o programa passa pelo rótulo fim:, e desta vez ele terminou por outro caminho.
Confira para onde vão os saltos e se o fim: ainda está no arquivo.
""",
    Situacao.VALOR_ERRADO: """
O programa terminou sem cair, mas algum valor não ficou como o cabeçalho pede. A tecla x mostra o que cada instrução
mudou, na ordem: procure a primeira em que o valor não é o que você esperava.
""",
    Situacao.SAIDA_DIFERENTE: """
O que o programa escreveu não é o que o cabeçalho pede. Confira o endereço e a quantidade de bytes do que foi
escrito. A tecla x mostra o que cada instrução mudou.
""",
    Situacao.CODIGO_DIFERENTE: """
O código de saída é o que está no x0 na hora da chamada 93, e diz a quem chamou se deu tudo certo. Zero quer dizer
que sim.
""",
    Situacao.NAO_TERMINA: """
O programa não parou sozinho e precisei encerrá-lo. Procure um laço que nunca sai: o contador não muda, ou muda com
um sub, que não avisa ao salto, no lugar do subs. Se for em um ret, a função chamou outra sem guardar o x30, e volta
sempre para o mesmo lugar.
""",
}

SAIDA_DO_C = """
O programa em C terminou, mas o que ele escreveu não é o que o cabeçalho pede. Ele usa o que a sua parte devolve no x0
ou deixa na memória, então é ali que está a diferença. O C está inteiro no cabeçalho.
"""

OUTRA_TELA = """
A placa desligou normalmente, mas o que apareceu na tela dela não é o que o cabeçalho pede. O que foi digitado também
aparece, porque é o próprio programa que escreve cada letra. A tecla x mostra o que cada instrução mudou.
"""

SEM_DESLIGAR = """
A placa só para quando o programa a desliga, e desta vez isso não aconteceu. Se a linha acima é a da espera por uma
tecla, tudo o que foi digitado já tinha sido lido, e ninguém entendeu o desligar. Se é outra, procure ali um laço que
nunca sai.
"""

SEM_PARAR = """
A placa escreveu a mesma coisa sem parar, até eu desligá-la. Ela está voltando sempre para o mesmo ponto: o problema que
a levou até ali não foi resolvido, e acontece de novo assim que a função termina.
"""
