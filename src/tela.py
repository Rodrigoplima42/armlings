"""Tudo o que é impresso na tela."""

import re
import textwrap
from itertools import zip_longest
from pathlib import Path

from executor import Situacao, sem_comentario
from explicador import explicar
from realce import colorir
from terminal import amarelo, apagado, ciano, negrito, verde, vermelho
from valores import ARRANJO, com_sinal, escrever_decimal, ler_vetor, nome_do_endereco

MAX_LINHAS_SEM_FIM = 8
LARGURA_BARRA = 30
LARGURA_TEXTO = 76
MAX_PASSOS_ANTES, MAX_PASSOS_DEPOIS = 40, 15
MAX_LINHAS_DE_BYTES = 70
FLAGS = {"N (negativo)": 3, "Z (zero)": 2, "C (vai um)": 1, "V (estouro)": 0}
COMPARAM = ("cmp", "cmn", "tst", "fcmp", "ccmp")
BYTES_POR_LINHA = 8

TITULOS = {
    Situacao.NAO_MONTA: "O código ainda não virou programa",
    Situacao.CAIU: "Um erro derrubou o programa",
    Situacao.NAO_CHEGOU: "O programa terminou sem passar pelo fim:",
    Situacao.VALOR_ERRADO: "Roda, mas o resultado não é o esperado",
    Situacao.SAIDA_DIFERENTE: "Roda, mas a saída não é a esperada",
    Situacao.CODIGO_DIFERENTE: "Roda, mas não terminou como deveria",
    Situacao.NAO_TERMINA: "O programa não termina",
}


def cabecalho(curso, exercicio):
    feitos, total = curso.total_feitos, len(curso.exercicios)
    cheio = feitos * LARGURA_BARRA // total
    barra = verde("█" * cheio) + apagado("░" * (LARGURA_BARRA - cheio))
    print(f"{negrito('ARMLINGS')}  {barra}  {feitos}/{total}\n")
    print(negrito(f"Exercício {exercicio.numero}: {exercicio.titulo}"))
    print(ciano(caminho(exercicio.arquivo)) + "\n")


def resultado(r):
    saida = r.saida
    if r.situacao is Situacao.NAO_TERMINA:
        saida = "\n".join(saida.split("\n")[:MAX_LINHAS_SEM_FIM])
    _saida(saida)
    _valores(r.valores)

    if r.passou:
        print(verde(negrito("✓ Passou!")))
        return
    print(vermelho(negrito(f"✗ {TITULOS[r.situacao]}")))
    if r.erro:
        _erro(r.erro)
        if len(r.erros) > 1:
            resto = f"e mais {len(r.erros) - 1} erro(s) depois deste, que podem ser consequência dele"
            print(apagado(resto) + "\n")
    if r.situacao is Situacao.SAIDA_DIFERENTE:
        _primeira_diferenca(r.esperada, r.saida)
    if r.situacao is Situacao.CODIGO_DIFERENTE:
        print(f"  Ele terminou com o código {r.codigo}, e deveria ser {r.codigo_esperado}.")


def _erro(erro):
    print()
    if not erro.linha:
        print(erro.mensagem + "\n")
        return
    print(vermelho(f"linha {erro.linha}: ") + erro.mensagem)
    print(apagado(f"{erro.linha:5} | ") + erro.trecho.replace("\t", "    "))
    if erro.sugestao:
        print(apagado("      o montador aceitaria: ") + erro.sugestao)
    print()


def _valores(valores):
    if not valores:
        return
    print(apagado("No fim do programa:"))
    largura = max(len(valor.nome) for valor in valores)
    for valor in valores:
        if valor.certo:
            print(verde(f"  ✓ {valor.nome:<{largura}} = {valor.obtido}"))
        else:
            print(vermelho(f"  ✗ {valor.nome:<{largura}} = {valor.obtido}") + f", e deveria ser {valor.esperado}")
    print()


def _saida(texto):
    if not texto.strip():
        return
    print(apagado("Saída do programa:"))
    for linha in texto.split("\n"):
        # Um programa com defeito pode escrever qualquer byte, até os que mudam a cor do terminal.
        print("  " + _visivel(linha))
    print()


def _visivel(linha):
    return "".join(letra if letra.isprintable() else "·" for letra in linha)


def _primeira_diferenca(esperada, obtida):
    pares = zip_longest(esperada.split("\n"), obtida.split("\n") if obtida else [])
    for numero, (a, b) in enumerate(pares, start=1):
        if a != b:
            print(f"  A primeira diferença está na linha {numero} da saída:")
            print("    esperado:", "(nada)" if a is None else f'"{a}"')
            print("    obtido:  ", "(nada)" if b is None else f'"{_visivel(b)}"')
            return


def dicas(exercicio, r, quantas):
    """O botão de dica: explica o erro atual e mostra as primeiras dicas do exercício."""
    print()
    if explicacao := explicar(r):
        print(amarelo(negrito("O que esse erro quer dizer")))
        _recuado("\n\n".join(textwrap.fill(" ".join(parte.split()), LARGURA_TEXTO) for parte in explicacao.split("\n\n")))
    total = len(exercicio.dicas)
    for numero, dica in enumerate(exercicio.dicas[: max(quantas, 0)], start=1):
        print(amarelo(negrito(f"Dica {numero} de {total}")))
        _recuado(dica)


def teoria(exercicio):
    """O botão de teoria: o que está por trás do exercício, sem entregar a resposta."""
    _com_titulo("Teoria: " + exercicio.teoria)


def introducao(curso, exercicio):
    """O começo de uma parte do curso. Aparece sozinha na primeira vez que o aluno chega lá."""
    _com_titulo(curso.introducao(exercicio))


def _com_titulo(texto):
    titulo, _, texto = texto.partition("\n")
    print(amarelo(negrito(titulo)) + "\n")
    for linha in texto.strip("\n").split("\n"):
        # Os exemplos de código são as linhas recuadas.
        print("  " + (colorir(linha) if linha.startswith("    ") else linha) if linha else "")


def passos(todos, simbolos, desistiu):
    """O programa em câmera lenta: cada instrução e o que ela mudou."""
    if todos is None:
        print("Aqui não há câmera lenta. Com dois threads, parar em cada instrução mudaria")
        print("justamente o que o exercício mostra: quem chega antes de quem.")
        return
    if not todos:
        print("O código ainda não virou programa, então não há passos para mostrar.")
        return
    print(amarelo(negrito(f"Passo a passo: {_quantos(len(todos))}")) + "\n")
    escondidos = len(todos) - MAX_PASSOS_ANTES - MAX_PASSOS_DEPOIS
    largura = min(38, max(len(_codigo(passo.trecho)) for passo in todos))
    for numero, passo in enumerate(todos):
        if escondidos > 0 and numero == MAX_PASSOS_ANTES:
            print(apagado(f"         ... e mais {_quantos(escondidos)} ..."))
        if escondidos <= 0 or numero < MAX_PASSOS_ANTES or numero >= len(todos) - MAX_PASSOS_DEPOIS:
            codigo = _codigo(passo.trecho)
            print(f"{apagado(f'{passo.linha:5} |')} {codigo:<{largura}}  {ciano(_mudanca(passo, codigo, simbolos))}".rstrip())
    if desistiu:
        print(amarelo("\nParei de acompanhar aqui. Se o número de voltas parece grande demais, há um laço que não termina."))
    print(apagado("\nÀ esquerda, a linha do arquivo. À direita, o que a instrução mudou."))


def _quantos(passos):
    return "1 instrução" if passos == 1 else f"{passos} instruções"


def _codigo(trecho):
    return " ".join(re.sub(r"^\s*[\w.$]+:", "", sem_comentario(trecho)).split())


def _mudanca(passo, codigo, simbolos):
    instrucao = codigo.split()[0].lower() if codigo else ""
    if instrucao in COMPARAM:
        return _flags(passo.flags)
    if instrucao.startswith(("b.", "cb", "tb")):
        return "saltou" if passo.saltou else "não saltou"
    if passo.mudou is None:
        return ""
    # Um x só muda por inteiro, mas o que a linha cita pode ser a metade dele.
    mudou = [_escrever_mudanca(nome, valor, codigo, simbolos) for nome, valor in passo.mudou.items()]
    if instrucao in ("subs", "adds", "ands", "negs"):
        mudou.append(_flags(passo.flags))
    if mudou:
        return ", ".join(mudou)
    if passo.saltou:
        return "saltou"
    return "guardou na memória" if instrucao.startswith("st") else "nada mudou"


def _flags(flags):
    ligadas = [nome for nome, bit in FLAGS.items() if flags >> bit & 1]
    return "ligou " + ", ".join(ligadas) if ligadas else "nenhuma flag ligada"


def _escrever_mudanca(nome, valor, codigo, simbolos):
    if nome[0] == "v":
        return _vetor(nome, valor, codigo)
    metade = "w" + nome[1:]
    if nome[0] == "x" and valor < 1 << 32 and re.search(rf"\b{metade}\b", codigo):
        return f"{metade} = {_valor(valor, simbolos, '0x' in codigo, 32)}"
    return f"{nome} = {_valor(valor, simbolos, '0x' in codigo)}"


def _vetor(nome, valor, codigo):
    """Os mesmos 128 bits são um número com vírgula ou vários inteiros, conforme a instrução."""
    citado = re.search(rf"\b(?:v{nome[1:]}\.\d+[bhsd]|[bhsdq]{nome[1:]})\b", codigo)
    if not citado or citado[0][0] == "q":
        return f"{nome} = 0x{valor:x}"
    achado, instrucao = citado[0], codigo.split()[0].lower()
    if achado[0] in "bh":
        bits = 8 if achado[0] == "b" else 16
        return f"{achado} = {com_sinal(valor & (1 << bits) - 1, bits)}"
    if achado[0] in "ds" and instrucao in ("addv", "add", "uaddlv", "smaxv", "sminv"):
        return f"{achado} = {com_sinal(valor & 0xFFFFFFFF, 32) if achado[0] == 's' else valor}"
    decimal = instrucao.startswith(("f", "scvtf", "ucvtf")) and bool(ARRANJO.match(achado)) and achado[-1] in "sd"
    lido = ler_vetor(valor, achado, decimal)
    return f"{achado} = " + (", ".join(map(escrever_decimal, lido)) if isinstance(lido, list) else escrever_decimal(lido))


def _valor(valor, simbolos, em_hexadecimal=False, bits=64):
    if nome := nome_do_endereco(valor, simbolos):
        return f"endereço de {nome}"
    assinado = com_sinal(valor, bits)
    return str(assinado) if abs(assinado) < 0x400000 and not em_hexadecimal else f"0x{valor:x}"


def bytes_das_linhas(linhas):
    """O que o processador recebe no lugar de cada linha."""
    if not linhas:
        print("O código ainda não virou programa, então não há bytes para mostrar.")
        return
    total = sum(len(texto) // 2 for texto, _ in linhas)
    print(amarelo(negrito(f"O que cada linha virou: {total} bytes")) + "\n")
    for texto, trecho in linhas[:MAX_LINHAS_DE_BYTES]:
        pares = [texto[i : i + 2].lower() for i in range(0, len(texto), 2)]
        mostrar = " ".join(pares[:BYTES_POR_LINHA]) + (" ..." if len(pares) > BYTES_POR_LINHA else "")
        print(f"  {apagado(f'{mostrar:<{BYTES_POR_LINHA * 3 + 3}}')} {' '.join(sem_comentario(trecho).split())}")
    if len(linhas) > MAX_LINHAS_DE_BYTES:
        print(apagado(f"  e mais {len(linhas) - MAX_LINHAS_DE_BYTES} linhas"))
    print(apagado("\nToda instrução tem 4 bytes. O que depende de um endereço ainda está incompleto: quem termina é o ld."))


def _recuado(texto):
    for linha in texto.split("\n"):
        print("  " + linha)
    print()


def solucao(exercicio):
    print(apagado(f"Compare com uma solução possível: {caminho(exercicio.solucao)}"))


def mapa(curso, atual):
    """Uma linha por tópico, para caber na tela."""
    print(negrito(f"Progresso: {curso.total_feitos}/{len(curso.exercicios)}") + "\n")
    for topico, grupo in curso.por_topico:
        marcas = "".join(amarelo("▶") if e == atual else _marca(curso, e) for e in grupo)
        print(f"  {topico:<24} {grupo[0].numero:3} a {grupo[-1].numero:<3}  {marcas}")
    print()


def lista(curso):
    for topico, grupo in curso.por_topico:
        print(negrito(topico))
        for e in grupo:
            print(f"  {_marca(curso, e)} {e.numero:3}  {e.titulo}")
    print(f"\nFeitos: {curso.total_feitos}/{len(curso.exercicios)}")


def _marca(curso, exercicio):
    return verde("✓") if curso.feito(exercicio) else apagado("·")


def fim():
    print(verde(negrito("Você terminou todos os exercícios. Parabéns!")))


def caminho(arquivo):
    """Relativo à pasta atual, se estiver dentro dela."""
    atual = Path.cwd()
    return str(arquivo.relative_to(atual) if arquivo.is_relative_to(atual) else arquivo)
