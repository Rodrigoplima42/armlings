"""Monta, liga e roda os exercícios em uma pasta temporária."""

import functools
import os
import re
import shutil
import subprocess
import tempfile
from dataclasses import dataclass, field
from enum import Enum, auto
from pathlib import Path

import queda
import valores
from vigia import MAX_PASSOS, Pedido, vigiar

LIMITE_FERRAMENTAS = 60  # segundos
REPETICOES = 3
PREFIXO = "aarch64-linux-gnu-"
QEMU = next((nome for nome in ("qemu-aarch64-static", "qemu-aarch64") if shutil.which(nome)), "qemu-aarch64")
QEMU_DA_PLACA = "qemu-system-aarch64"

# Um aviso do montador quase sempre é um erro de verdade.
MONTAR = [PREFIXO + "as", "-march=armv8.1-a", "-g", "--fatal-warnings"]
LIGAR_SOZINHO = [PREFIXO + "ld", "-z", "noexecstack"]
LIGAR_NA_PLACA = [*LIGAR_SOZINHO, "-Ttext=0x40080000"]  # a memória da placa começa em 0x40000000
COMPILAR_C = [PREFIXO + "gcc", "-std=gnu17", "-O1", "-Wall", "-c"]
LIGAR_COM_C = [PREFIXO + "gcc", "-static", "-z", "noexecstack"]
PLACA = [
    QEMU_DA_PLACA, "-machine", "virt", "-cpu", "cortex-a72", "-nic", "none", "-display", "none", "-monitor", "none",
    # O tempo da placa anda com as instruções, e não com o relógio: o resultado é sempre o mesmo.
    "-icount", "shift=7,sleep=off",
]  # fmt: skip

DIAGNOSTICO = re.compile(r"^.+?:(\d+): (?:Error|Warning|Fatal error): (.*)$")
SUGESTAO = re.compile(r"^.+?:(\d+): Info: +\t(.+)$")
NAO_DEFINIDO = re.compile(r"undefined reference to [`'](.+?)'")
LINHA_DO_LIGADOR = re.compile(r"\.s:(\d+)")
FORA_DO_ALCANCE = re.compile(r"relocation truncated to fit")
SECAO_DO_ALUNO = re.compile(r"^ \.text\S*\s+0x([0-9a-f]+)\s+0x([0-9a-f]+) \S*exercicio\.o$", re.MULTILINE)
LINHA_DO_DWARF = re.compile(r"^\S+\s+(\d+)\s+0x([0-9a-f]+)")
LISTAGEM = re.compile(r"^ *(\d+) [0-9a-f]{4,} ([0-9A-F ]+?) *(?:\t.*)?$")
CONTINUACAO = re.compile(r"^ *(\d+) +([0-9A-F ]+)$")


class Situacao(Enum):
    PASSOU = auto()
    NAO_MONTA = auto()
    CAIU = auto()  # o Linux, a placa ou o vigia derrubou o programa
    NAO_CHEGOU = auto()  # terminou sem passar pelo rótulo fim
    VALOR_ERRADO = auto()  # um registrador, a memória ou um arquivo não ficou como devia
    SAIDA_DIFERENTE = auto()
    CODIGO_DIFERENTE = auto()
    NAO_TERMINA = auto()


@dataclass
class Erro:
    """Um problema em um ponto do exercício. A linha é 0 quando não é de nenhuma específica."""

    mensagem: str
    linha: int = 0
    trecho: str = ""
    codigo: str = ""  # o tipo de queda
    sugestao: str = ""  # como o montador escreveria a linha


@dataclass
class Resultado:
    situacao: Situacao
    saida: str = ""
    esperada: str = ""
    erros: list = field(default_factory=list)
    valores: list = field(default_factory=list)  # o que foi conferido no fim
    codigo: int = 0
    codigo_esperado: int = 0
    na_placa: bool = False
    com_c: bool = False

    @property
    def passou(self):
        return self.situacao is Situacao.PASSOU

    @property
    def erro(self):
        """O primeiro. Os seguintes, em geral, são consequência dele."""
        return self.erros[0] if self.erros else None


@dataclass
class Montado:
    """O programa pronto, e onde está cada coisa dentro dele."""

    programa: Path
    texto: list  # as faixas de endereços do código do aluno
    simbolos: dict  # nome: endereço
    linhas: dict  # endereço de cada instrução: linha do arquivo
    fonte: list  # as linhas do arquivo

    def linha_de(self, endereco):
        return self.linhas.get(endereco, 0)

    def no_texto(self, endereco):
        return any(inicio <= endereco < fim for inicio, fim in self.texto)

    def trecho(self, linha):
        return self.fonte[linha - 1] if 1 <= linha <= len(self.fonte) else ""


@dataclass
class Passo:
    linha: int
    trecho: str
    mudou: dict | None  # registrador e valor, ou None se foi a última, e não se sabe
    flags: int
    saltou: bool


def avaliar(exercicio, fonte):
    """A fonte é o arquivo do aluno, o original ou a solução do exercício."""
    # Com threads, um programa errado às vezes acerta por sorte. Três vezes seguidas, quase nunca.
    for _ in range(REPETICOES if exercicio.com_threads else 1):
        resultado = _avaliar_uma_vez(exercicio, fonte)
        if not resultado.passou:
            break
    return resultado


def _avaliar_uma_vez(exercicio, fonte):
    with tempfile.TemporaryDirectory(prefix="armlings-") as pasta:
        montado = _montar(exercicio, fonte, Path(pasta))
        if isinstance(montado, list):
            return Resultado(Situacao.NAO_MONTA, erros=montado)
        relato = _rodar(exercicio, montado, Path(pasta), 0 if exercicio.placa else MAX_PASSOS)
        saida = _normalizar(relato.saida)

        if relato.problema == "tempo":
            linha = queda.linha_do_laco(relato, montado)
            erros = [Erro("era aqui que ele estava quando o tempo acabou", linha, montado.trecho(linha))] if linha else []
            return Resultado(Situacao.NAO_TERMINA, saida, erros=erros, na_placa=exercicio.placa)
        if caiu := queda.ler(relato, montado):
            codigo, mensagem, linha = caiu
            return Resultado(Situacao.CAIU, saida, erros=[Erro(mensagem, linha, montado.trecho(linha), codigo)])

        conferidos = valores.conferir(exercicio, relato, montado.simbolos)
        for nome, texto in exercicio.arquivos_esperados.items():
            achado = Path(pasta) / "trabalho" / nome
            obtido = achado.read_text(encoding="utf-8", errors="replace") if achado.exists() else None
            conferidos.append(valores.conferir_arquivo(nome, texto, obtido))

    pronto = Resultado(
        Situacao.PASSOU, saida, valores=conferidos, codigo=relato.codigo or 0, na_placa=exercicio.placa
    )
    pronto.com_c = bool(exercicio.codigo_c)
    pronto.codigo_esperado = exercicio.codigo_esperado
    if (exercicio.registradores_esperados or exercicio.memoria_esperada) and relato.fim is None:
        pronto.situacao = Situacao.NAO_CHEGOU
    elif not all(valor.certo for valor in conferidos):
        pronto.situacao = Situacao.VALOR_ERRADO
    elif exercicio.saida_esperada is not None and _normalizar(exercicio.saida_esperada) != saida:
        pronto.situacao = Situacao.SAIDA_DIFERENTE
        pronto.esperada = _normalizar(exercicio.saida_esperada)
    elif pronto.codigo != pronto.codigo_esperado:
        pronto.situacao = Situacao.CODIGO_DIFERENTE
    return pronto


def passo_a_passo(exercicio, fonte):
    """Cada instrução executada e o que ela mudou, os nomes dos endereços e se o vigia desistiu antes do
    fim. Sem nenhuma instrução se o arquivo não monta, e None no lugar delas se há threads."""
    if exercicio.com_threads:
        return None, {}, False
    with tempfile.TemporaryDirectory(prefix="armlings-") as pasta:
        montado = _montar(exercicio, fonte, Path(pasta))
        if isinstance(montado, list):
            return [], {}, False
        relato = _rodar(exercicio, montado, Path(pasta), MAX_PASSOS)
    passos = []
    for antes, depois in zip(relato.passos, relato.passos[1:] + [None]):
        linha = montado.linha_de(antes["pc"])
        if not linha:
            continue  # estava em uma função do C
        mudou = None
        if depois:
            # Um v só aparece no passo quando a instrução anterior mexeu nele.
            mudou = {n: v for n, v in depois.items() if n not in ("pc", "nzcv") and (n[0] == "v" or antes[n] != v)}
        saltou = depois is not None and depois["pc"] != antes["pc"] + 4
        passos.append(Passo(linha, montado.trecho(linha), mudou, depois["nzcv"] if depois else 0, saltou))
    return passos, montado.simbolos, relato.muitos


def bytes_das_linhas(fonte):
    """[(bytes, linha do arquivo), ...] para tudo o que virou byte, ou vazio se o arquivo não monta."""
    with tempfile.TemporaryDirectory(prefix="armlings-") as pasta:
        feito = _ferramenta([*MONTAR, "-aln", "--listing-cont-lines=9", fonte, "-o", Path(pasta) / "x.o"])
    if feito.returncode != 0:
        return []
    linhas = fonte.read_text(encoding="utf-8", errors="replace").splitlines()
    achados = {}
    for linha in feito.stdout.splitlines():
        if m := LISTAGEM.match(linha) or CONTINUACAO.match(linha):
            achados[int(m[1])] = achados.get(int(m[1]), "") + m[2].replace(" ", "")
    return [(texto, linhas[numero - 1]) for numero, texto in achados.items() if numero <= len(linhas)]


def fazer_programa(exercicio, destino):
    """Deixa em destino o programa do aluno pronto para usar, fora do vigia."""
    with tempfile.TemporaryDirectory(prefix="armlings-") as pasta:
        montado = _montar(exercicio, exercicio.arquivo, Path(pasta))
        destino.parent.mkdir(parents=True, exist_ok=True)
        destino.unlink(missing_ok=True)
        destino.write_bytes(montado.programa.read_bytes())


def ligar_a_placa(programa):
    """O comando que liga a placa neste terminal, com o relógio de verdade."""
    sem_icount = [parte for parte in PLACA if parte != "-icount" and not parte.startswith("shift=")]
    return [*sem_icount, "-serial", "stdio", "-kernel", str(programa)]


def _montar(exercicio, fonte, pasta):
    """O programa montado, ou a lista de erros."""
    linhas = fonte.read_text(encoding="utf-8", errors="replace").splitlines()
    objeto, programa, mapa = pasta / "exercicio.o", pasta / "programa", pasta / "mapa"
    feito = _ferramenta([*MONTAR, fonte, "-o", objeto])
    if feito.returncode != 0:
        return _ler_erros(feito.stderr, linhas)

    objetos = [objeto]
    if exercicio.codigo_c:
        teste = pasta / "teste.c"
        teste.write_text(exercicio.codigo_c, encoding="utf-8")
        objetos.append(pasta / "teste.o")
        _ferramenta([*COMPILAR_C, *_onde_esta_o_c(), teste, "-o", objetos[-1]]).check_returncode()
    com_c = exercicio.codigo_c or any(re.match(r"\s*\.glob[a]?l\s+main\b", linha) for linha in linhas)
    if com_c:
        ligar = [*LIGAR_COM_C, *_onde_esta_o_c(), f"-Wl,-Map={mapa}"]
    else:
        ligar = [*(LIGAR_NA_PLACA if exercicio.placa else LIGAR_SOZINHO), f"-Map={mapa}"]
    feito = _ferramenta([*ligar, *objetos, "-o", programa])
    if feito.returncode != 0 or "cannot find entry symbol" in feito.stderr:
        return _ler_erros_do_ligador(feito.stderr, linhas)

    texto = [(int(i, 16), int(i, 16) + int(t, 16)) for i, t in SECAO_DO_ALUNO.findall(mapa.read_text(errors="replace"))]
    texto = [(inicio, fim) for inicio, fim in texto if fim > inicio]
    simbolos = {}
    for linha in _ferramenta([PREFIXO + "nm", programa]).stdout.splitlines():
        partes = linha.split()
        if len(partes) == 3 and not partes[2].startswith("$"):
            simbolos[partes[2]] = int(partes[0], 16)
    enderecos = {}
    for linha in _ferramenta([PREFIXO + "objdump", "--dwarf=decodedline", programa]).stdout.splitlines():
        if m := LINHA_DO_DWARF.match(linha):
            endereco = int(m[2], 16)
            if any(inicio <= endereco < fim for inicio, fim in texto):
                enderecos.setdefault(endereco, int(m[1]))
    if not enderecos:
        return [Erro("o programa não tem nenhuma instrução")]
    return Montado(programa, texto, simbolos, enderecos, linhas)


@functools.cache
def _onde_esta_o_c():
    """O Debian deixa a biblioteca do C para ARM onde o gcc a procura. O Fedora, não."""
    pastas = sorted(Path("/usr/aarch64-redhat-linux/sys-root").glob("*/usr/include/stdio.h"))
    opcoes = [f"--sysroot={pastas[-1].parents[2]}"] if pastas else []
    # O gcc 16 junta sozinho a libatomic, que o pacote do Fedora não traz. Os mais antigos não têm a opção.
    sem_atomic = "-fno-link-libatomic"
    teste = _ferramenta([PREFIXO + "gcc", sem_atomic, "-E", "-x", "c", "/dev/null"])
    return [*opcoes, sem_atomic] if teste.returncode == 0 else opcoes


def _ferramenta(comando):
    # Mensagens em inglês, para o explicador reconhecê-las.
    ambiente = {**os.environ, "LC_ALL": "C.UTF-8", "LANGUAGE": ""}
    return subprocess.run(
        comando, capture_output=True, text=True, errors="replace", env=ambiente, timeout=LIMITE_FERRAMENTAS
    )


def _ler_erros(saida, linhas):
    erros = []
    for linha in saida.splitlines():
        if m := DIAGNOSTICO.match(linha):
            numero = int(m[1])
            trecho = linhas[numero - 1] if numero <= len(linhas) else ""
            erros.append(Erro(m[2], numero, trecho))
        elif (m := SUGESTAO.match(linha)) and erros and not erros[-1].sugestao:
            erros[-1].sugestao = " ".join(m[2].split())
    # Um nome que falta só é notado no fim, mas a ordem que ajuda é a do arquivo.
    return sorted(erros, key=lambda erro: erro.linha) or [Erro(saida.strip())]


def _ler_erros_do_ligador(saida, linhas):
    if "cannot find entry symbol" in saida:
        return [Erro("cannot find entry symbol _start")]
    erros = []
    for linha in saida.splitlines():
        onde = LINHA_DO_LIGADOR.search(linha)
        numero = int(onde[1]) if onde else 0
        if m := NAO_DEFINIDO.search(linha):
            # Sem o número da linha, vale a primeira que usa o nome.
            uso = re.compile(rf"\b{re.escape(m[1])}\b")
            numero = numero or next((n for n, texto in enumerate(linhas, 1) if uso.search(sem_comentario(texto))), 0)
            erros.append(Erro(f"undefined reference to '{m[1]}'", numero, linhas[numero - 1] if numero else ""))
        elif FORA_DO_ALCANCE.search(linha):
            erros.append(Erro("relocation truncated to fit", numero, linhas[numero - 1] if numero else ""))
    return erros or [Erro(saida.strip())]


def sem_comentario(linha):
    return re.sub(r"""("[^"]*"|'[^']*')|//.*|/\*.*?\*/""", lambda m: m[1] or "", linha)


def _rodar(exercicio, montado, pasta, max_passos):
    trabalho = pasta / "trabalho"
    trabalho.mkdir(parents=True)
    for nome, texto in exercicio.arquivos.items():
        (trabalho / nome).write_text(texto, encoding="utf-8")
    soquete = pasta / "s"
    if exercicio.placa:
        depurador = ["-chardev", f"socket,id=gdb,path={soquete},server=on,wait=off", "-gdb", "chardev:gdb", "-S"]
        tela = ["-chardev", "stdio,id=tela,signal=off", "-serial", "chardev:tela"]
        comando = [*PLACA, *tela, *depurador, "-kernel", montado.programa]
    else:
        comando = [QEMU, "-g", soquete, montado.programa, *exercicio.argumentos]
    pedido = Pedido(
        comando=list(map(str, comando)),
        soquete=soquete,
        pasta=pasta,
        entrada=exercicio.entrada,
        texto=montado.texto,
        fim=montado.simbolos.get("fim", 0),
        entradas=[e for nome, e in montado.simbolos.items() if montado.no_texto(e) and _e_global(nome, montado)],
        memoria=valores.lugares(exercicio, montado.simbolos),
        placa=exercicio.placa,
        threads=exercicio.com_threads,
        # Com dois threads, andar passo a passo mudaria justamente o que o exercício mostra.
        max_passos=0 if exercicio.com_threads else max_passos,
    )
    return vigiar(pedido)


def _e_global(nome, montado):
    return any(re.match(rf"\s*\.glob[a]?l\s+(?:.*,\s*)?{re.escape(nome)}\b", linha) for linha in montado.fonte)


def _normalizar(texto):
    """Ignora espaços no fim das linhas e linhas em branco no fim do texto. O que foi apagado some, como
    sumiria na tela."""
    while (sem_apagadas := re.sub("[^\n\b]\b \b", "", texto)) != texto:
        texto = sem_apagadas
    return "\n".join(linha.rstrip() for linha in texto.replace("\r", "").split("\n")).rstrip()
