"""Compara os registradores, a memória e os arquivos do fim do programa com o que o cabeçalho pede."""

import re
import struct
from dataclasses import dataclass

TAMANHOS = {".byte": 1, ".ascii": 1, ".asciz": 1, ".hword": 2, ".word": 4, ".quad": 8}
COM_VIRGULA = {".single": "<f", ".double": "<d"}
ITEM = re.compile(r'"([^"]*)"|\'([^\']*)\'|([^,\s]+)')
ARRANJO = re.compile(r"v(\d+)\.(\d+)([bhsd])$")
LARGURAS = {"b": 1, "h": 2, "s": 4, "d": 8}

# Nome de cada registrador: (o inteiro, quantos bits). O w é a metade de baixo do x de mesmo número.
PARTES = {"sp": ("sp", 64), "lr": ("x30", 64), "fp": ("x29", 64)}
PARTES |= {f"x{n}": (f"x{n}", 64) for n in range(31)} | {f"w{n}": (f"x{n}", 32) for n in range(31)}
VETORIAIS = [f"{letra}{n}" for letra in "vqdsh" for n in range(32)]


@dataclass
class Valor:
    nome: str
    esperado: str
    obtido: str
    certo: bool


def ler_parte(registradores, nome):
    inteiro, bits = PARTES[nome]
    return registradores[inteiro] & (1 << bits) - 1, bits


def com_sinal(valor, bits):
    return valor - (1 << bits) if valor >> (bits - 1) else valor


def ler_vetor(valor, nome, decimal=False):
    """O que há em d0, s0 ou v0.4s, como número com vírgula ou como uma lista de números."""
    if nome[0] == "d":
        return struct.unpack_from("<d", valor.to_bytes(16, "little"))[0]
    if nome[0] == "s":
        return struct.unpack_from("<f", valor.to_bytes(16, "little"))[0]
    _, quantos, letra = ARRANJO.match(nome).groups()
    tamanho = LARGURAS[letra]
    dados = valor.to_bytes(16, "little")
    if decimal:
        return list(struct.unpack_from(f"<{quantos}{'f' if letra == 's' else 'd'}", dados))
    pedacos = (dados[i * tamanho : (i + 1) * tamanho] for i in range(int(quantos)))
    return [int.from_bytes(pedaco, "little", signed=True) for pedaco in pedacos]


def nome_do_endereco(valor, simbolos):
    """O nome que o aluno deu a este endereço, se houver."""
    if valor < 0x1000:
        return None  # é só um número pequeno
    return next((n for n, e in simbolos.items() if e == valor and not n.startswith(("_", ".")) and n != "fim"), None)


def conferir(exercicio, relato, simbolos):
    if relato.fim is None:
        return []
    conferidos = []
    for nome, esperado in exercicio.registradores_esperados:
        if nome not in PARTES:
            conferidos.append(_conferir_vetor(nome, esperado, relato.fim))
            continue
        valor, bits = ler_parte(relato.fim, nome)
        certo = valor == int(esperado, 0) & (1 << bits) - 1
        obtido = esperado if certo else _como(esperado, valor, bits)
        if not certo and (rotulo := nome_do_endereco(valor, simbolos)):
            obtido += f" (o endereço de {rotulo})"
        conferidos.append(Valor(nome, esperado, obtido, certo))
    for nome, tipo, itens in exercicio.memoria_esperada:
        esperado = _em_bytes(tipo, itens)
        obtido = relato.memoria.get(simbolos.get(nome), b"")
        certo = obtido == esperado
        conferidos.append(Valor(nome, itens, itens if certo else _escrever(tipo, itens, obtido), certo))
    return conferidos


def _conferir_vetor(nome, esperado, registradores):
    valor = registradores["v" + re.sub(r"\D.*", "", nome[1:])]
    obtido = ler_vetor(valor, nome, "." in esperado)
    texto = ", ".join(map(escrever_decimal, obtido if isinstance(obtido, list) else [obtido]))
    certo = [float(item) for item in esperado.split(",")] == (obtido if isinstance(obtido, list) else [obtido])
    return Valor(nome, esperado, esperado if certo else texto, certo)


def escrever_decimal(numero):
    if isinstance(numero, int):
        return str(numero)
    return f"{numero:.10g}" if numero == 0 or 1e-4 <= abs(numero) < 1e15 else f"{numero:.3e}"


def conferir_arquivo(nome, esperado, obtido):
    if obtido is None:
        return Valor(f"arquivo {nome}", _em_uma_linha(esperado), "não foi criado", False)
    return Valor(f"arquivo {nome}", _em_uma_linha(esperado), _em_uma_linha(obtido), esperado == obtido)


def lugares(exercicio, simbolos):
    """O endereço e o tamanho do que ler da memória no fim."""
    pedidos = [(nome, len(_em_bytes(tipo, itens))) for nome, tipo, itens in exercicio.memoria_esperada]
    return [(simbolos[nome], tamanho) for nome, tamanho in pedidos if nome in simbolos]


def _como(modelo, valor, bits):
    """Escreve o valor do mesmo jeito que o esperado: em hexadecimal, com sinal ou sem."""
    if modelo.startswith("0x"):
        return f"0x{valor:x}"
    if modelo.startswith("0b"):
        return f"0b{valor:0{len(modelo) - 2}b}"
    # Perto do limite, quase sempre é um negativo, e não um número enorme.
    assinado = com_sinal(valor, bits)
    return str(assinado if modelo.startswith("-") or -(1 << 31) <= assinado < 0 and bits == 64 else valor)


def _itens(texto):
    """Os de "ANA", 0, -5: um texto vira bytes, e um número continua número."""
    for m in ITEM.finditer(texto):
        yield (m[1] or m[2] or "").encode() if m[3] is None else int(m[3], 0)


def _em_bytes(tipo, texto):
    if tipo in COM_VIRGULA:
        return b"".join(struct.pack(COM_VIRGULA[tipo], float(item)) for item in texto.split(","))
    tamanho = TAMANHOS[tipo]
    pronto = b""
    for item in _itens(texto):
        pronto += item if isinstance(item, bytes) else (item & (1 << 8 * tamanho) - 1).to_bytes(tamanho, "little")
    return pronto + b"\0" if tipo == ".asciz" else pronto


def _escrever(tipo, modelo, conteudo):
    if not conteudo:
        return "(não achei na memória)"
    if tipo in COM_VIRGULA:
        return ", ".join(escrever_decimal(numero) for (numero,) in struct.iter_unpack(COM_VIRGULA[tipo], conteudo))
    if '"' in modelo or "'" in modelo:
        # O que é letra vai entre aspas, e o resto, como número.
        conteudo = conteudo[:-1] if tipo == ".asciz" and conteudo[-1:] == b"\0" else conteudo
        partes = re.findall(rb"[ !#-~]+|[^ !#-~]", conteudo)
        return ", ".join(f'"{p.decode()}"' if 32 <= p[0] < 127 and p != b'"' else str(p[0]) for p in partes)
    tamanho = TAMANHOS[tipo]
    numeros = [int.from_bytes(conteudo[i : i + tamanho], "little") for i in range(0, len(conteudo), tamanho)]
    if "-" in modelo:
        numeros = [com_sinal(numero, 8 * tamanho) for numero in numeros]
    return ", ".join(map(str, numeros))


def _em_uma_linha(texto):
    return '"' + texto.removesuffix("\n").replace("\n", "\\n") + '"' if texto else "(vazio)"
