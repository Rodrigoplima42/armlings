"""Roda o programa do aluno dentro do QEMU e conta o que viu.

O QEMU tem um depurador embutido, que conversa por um soquete com o mesmo protocolo do gdb. Por ele, o
vigia faz o programa andar uma instrução por vez, lê os registradores e descobre onde ele caiu.
"""

import contextlib
import os
import re
import resource
import select
import signal
import socket
import struct
import subprocess
import time
from dataclasses import dataclass, field
from pathlib import Path

MAX_PASSOS = 5000  # daí em diante, o programa corre solto
LIMITE = 3  # segundos
LIMITE_PARA_ABRIR = 10  # segundos para o QEMU abrir, que não contam no limite do programa
MAX_ATRASO = 9  # segundos a mais, no máximo, se o computador estiver ocupado com outras coisas
LIMITE_SAIDA = 50_000  # bytes
PILHA_LIDA = 64
QUIETO, SEM_NADA = 0.02, 0.3  # segundos sem escrever, para a placa receber o que foi digitado
FATAIS = (signal.SIGSEGV, signal.SIGILL, signal.SIGBUS, signal.SIGFPE, signal.SIGTRAP, signal.SIGABRT)
SINAL_DE_PARADA = signal.SIGQUIT  # um dos poucos que o QEMU entrega ao depurador em vez de morrer

# As chamadas ao Linux que os exercícios usam. Um número errado no x8 pode virar qualquer outra, e algumas
# fazem estrago: a 129, por exemplo, encerra programas.
CONHECIDAS = {
    56: "openat", 57: "close", 62: "lseek", 63: "read", 64: "write", 93: "exit", 94: "exit_group",
    101: "nanosleep", 113: "clock_gettime", 172: "getpid", 214: "brk", 278: "getrandom",
}  # fmt: skip

# Onde o processador vai parar em uma exceção quando ninguém disse aonde ir, na placa sem Linux.
VETORES = range(0, 0x800, 0x80)
EXCECAO = ("ELR_EL1", "ESR_EL1", "FAR_EL1")


@dataclass
class Relato:
    """O que se viu. Cada passo são os registradores logo antes de uma instrução."""

    passos: list = field(default_factory=list)
    muitos: bool = False
    fim: dict | None = None  # os registradores na passagem pelo rótulo fim
    memoria: dict = field(default_factory=dict)
    codigo: int | None = None
    problema: str = ""  # tempo, chamada, desalinhada, sinal, threads ou excecao
    registradores: dict = field(default_factory=dict)  # os da hora do problema
    sinal: tuple = (0, 0, 0)  # número, detalhe e endereço
    pilha: list = field(default_factory=list)
    saida: str = ""


@dataclass
class Pedido:
    """O que rodar e onde olhar."""

    comando: list
    soquete: object  # o caminho em que o QEMU espera o depurador
    pasta: object
    entrada: str
    texto: list  # as faixas de endereços do código do aluno
    fim: int = 0
    entradas: list = field(default_factory=list)  # por onde o código do aluno começa
    memoria: list = field(default_factory=list)  # [(endereço, tamanho), ...]
    placa: bool = False  # sem Linux
    threads: bool = False
    max_passos: int = MAX_PASSOS


class Tempo(Exception):
    pass


class Acabou(Exception):
    pass


def vigiar(pedido):
    entrada = pedido.pasta / "entrada"
    entrada.write_bytes(pedido.entrada.encode())
    with (
        entrada.open("rb") as origem,
        (pedido.pasta / "avisos").open("wb") as avisos,
        subprocess.Popen(
            pedido.comando,
            stdin=subprocess.PIPE if pedido.placa else origem,
            stdout=subprocess.PIPE,
            # Na placa, o programa só tem uma saída, e o resto são avisos do próprio QEMU.
            stderr=avisos if pedido.placa else subprocess.STDOUT,
            cwd=pedido.pasta / "trabalho",
            preexec_fn=_limitar,
        ) as processo,
    ):
        try:
            return _Vigia(pedido, processo).rodar()
        finally:
            processo.kill()  # não faz nada se já terminou


def _limitar():
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    resource.setrlimit(resource.RLIMIT_FSIZE, (10 << 20, 10 << 20))


class _Vigia:
    def __init__(self, pedido, processo):
        self.pedido = pedido
        self.processo = processo
        self.prazo = time.monotonic() + LIMITE_PARA_ABRIR
        self.uso_no_comeco = {}
        self.relato = Relato()
        self.saida = b""
        self.por_digitar = pedido.entrada.encode() if pedido.placa else b""
        self.quieto_desde = None  # o programa ainda não começou, ou acabou de escrever
        self.recebido = b""
        self.paradas = set()
        self.soquete = self._conectar()

    # A conversa com o QEMU

    def _conectar(self):
        soquete = socket.socket(socket.AF_UNIX)
        while True:
            try:
                soquete.connect(str(self.pedido.soquete))
                return soquete
            except OSError:
                if self.processo.poll() is not None or time.monotonic() > self.prazo:
                    lido = self.processo.stdout.read(2000) if self.processo.poll() is not None else b""
                    lido += (self.pedido.pasta / "avisos").read_bytes()
                    raise RuntimeError(f"o QEMU não abriu: {lido.decode(errors='replace').strip()}") from None
                time.sleep(0.002)

    def _mandar(self, texto):
        dados = texto.encode()
        try:
            self.soquete.sendall(b"$%s#%02x" % (dados, sum(dados) % 256))
        except OSError:
            raise Acabou from None

    def _receber(self, prazo, rodando=False):
        """A próxima resposta. Enquanto espera, guarda o que o programa escreve."""
        fontes = [self.soquete, self.processo.stdout]
        limite = prazo
        while True:
            if m := re.search(rb"\$([^#]*)#..", self.recebido, re.DOTALL):
                self.recebido = self.recebido[m.end() :]
                with contextlib.suppress(OSError):  # se esta foi a última, ele já saiu
                    self.soquete.sendall(b"+")
                return m[1]
            espera = max(0, limite - time.monotonic())
            if self.por_digitar and rodando:
                self._digitar()
                espera = min(espera, QUIETO)
            prontas = select.select(fontes, [], [], espera)[0]
            if not prontas:
                if time.monotonic() >= limite:
                    limite = prazo + self._atraso()
                    if time.monotonic() >= limite:
                        raise Tempo
                continue
            if self.processo.stdout in prontas:
                pedaco = self.processo.stdout.read1(65536)
                self.saida += pedaco
                self.quieto_desde = None
                if not pedaco:
                    fontes.remove(self.processo.stdout)
                if len(self.saida) > LIMITE_SAIDA:
                    raise Tempo
            if self.soquete in prontas:
                try:
                    pedaco = self.soquete.recv(65536)
                except OSError:
                    pedaco = b""
                if not pedaco:
                    raise Acabou
                self.recebido += pedaco

    def _digitar(self):
        """Uma pessoa só aperta a tecla depois de ler o que a tela pede."""
        if self.quieto_desde is None:
            self.quieto_desde, self.uso_antes = time.monotonic(), self._uso()
        silencio = QUIETO if self.saida else SEM_NADA
        if time.monotonic() - self.quieto_desde > silencio and self._esperando_a_tecla(silencio):
            # Direto, porque o que sobrasse no stdin daria erro ao fechá-lo, se o programa já tiver acabado.
            with contextlib.suppress(OSError):
                os.write(self.processo.stdin.fileno(), self.por_digitar)
            self.por_digitar = b""

    def _esperando_a_tecla(self, silencio):
        """Com o computador ocupado, a placa pode estar calada só porque está na fila do processador. Ela
        espera mesmo a tecla se já rodou esse tempo todo sem escrever, ou se está dormindo."""
        uso = self._uso()
        rodou = max((rodou - self.uso_antes.get(parte, (0,))[0] for parte, (rodou, _, _) in uso.items()), default=silencio)
        return rodou >= silencio or not any(ativa for _, _, ativa in uso.values())

    def _atraso(self):
        """Quanto tempo, desde o começo, o programa ficou pronto para rodar, mas na fila do processador."""
        inicio = self.uso_no_comeco
        filas = [na_fila - inicio.get(parte, (0, 0))[1] for parte, (_, na_fila, _) in self._uso().items()]
        return min(max(filas, default=0), MAX_ATRASO)

    def _uso(self):
        """De cada thread do QEMU: quantos segundos rodou, quantos ficou na fila, e se está ativa agora."""
        uso = {}
        with contextlib.suppress(OSError):
            for parte in Path(f"/proc/{self.processo.pid}/task").iterdir():
                with contextlib.suppress(OSError, ValueError, IndexError):  # ela pode acabar no meio da leitura
                    rodou, na_fila, *_ = (parte / "schedstat").read_text().split()
                    estado = (parte / "stat").read_text().rpartition(")")[2].split()[0]
                    uso[parte.name] = int(rodou) / 1e9, int(na_fila) / 1e9, estado == "R"
        return uso

    def _pedir(self, texto):
        self._mandar(texto)
        return self._receber(time.monotonic() + LIMITE)

    def _andar(self, jeito):
        """Uma instrução ("s") ou até a próxima parada ("c"). Devolve o número do sinal da parada."""
        self._mandar(f"vCont;{jeito}")
        resposta = self._receber(self.prazo, rodando=True)
        if resposta[:1] in b"WX":
            numero = int(resposta[1:3], 16)
            if resposta[:1] == b"W":
                self.relato.codigo = numero
            else:
                self.relato.problema, self.relato.sinal = "sinal", (numero, 0, 0)
            raise Acabou
        return int(resposta[1:3], 16)

    def _uma_instrucao(self, pc):
        """Quando um passo é um pedido ao Linux, o QEMU executa junto a instrução seguinte. Uma parada
        nela resolve."""
        seguinte = pc + 4
        if self.pedido.placa or not _e_svc(self.codigo.get(pc, 0)):
            return self._andar("s")
        ja_havia = seguinte in self.paradas
        self._parar_em([seguinte])
        sinal = self._andar("c")
        if not ja_havia:
            self._tirar([seguinte])
        return sinal

    def _registradores(self):
        dados = bytes.fromhex(self._pedir("g")[: 268 * 2].replace(b"x", b"0").decode())
        *valores, estado = struct.unpack("<33QI", dados)
        return {**{f"x{n}": valores[n] for n in range(31)}, "sp": valores[31], "pc": valores[32], "nzcv": estado >> 28}

    def _vetor(self, numero):
        return int.from_bytes(bytes.fromhex(self._pedir(f"p{34 + numero:x}").decode()), "little")

    def _ler(self, endereco, tamanho):
        """Os bytes da memória, ou vazio se o endereço não existe."""
        lido = b""
        while tamanho:
            pedaco = min(tamanho, 2048)
            resposta = self._pedir(f"m{endereco:x},{pedaco:x}")
            if resposta[:1] == b"E" or not resposta:
                return lido
            lido += bytes.fromhex(resposta.decode())
            endereco, tamanho = endereco + pedaco, tamanho - pedaco
        return lido

    def _parar_em(self, enderecos):
        for endereco in set(enderecos) - self.paradas:
            self._pedir(f"Z0,{endereco:x},4")
            self.paradas.add(endereco)

    def _tirar(self, enderecos):
        for endereco in set(enderecos) & self.paradas:
            self._pedir(f"z0,{endereco:x},4")
            self.paradas.discard(endereco)

    # O programa

    def rodar(self):
        try:
            self._pedir("?")
            self.codigo = {}
            for inicio, fim in self.pedido.texto:
                for posicao, (instrucao,) in enumerate(struct.iter_unpack("<I", self._ler(inicio, (fim - inicio) & ~3))):
                    self.codigo[inicio + 4 * posicao] = instrucao
            self.prazo = time.monotonic() + LIMITE
            self.uso_no_comeco = self._uso()
            if self.pedido.max_passos:
                self._passo_a_passo()
            self._solto()
        except Acabou:
            self._esvaziar()
        except Tempo:
            self._parar_no_meio()
        self.relato.saida = self.saida.decode(errors="replace")
        return self.relato

    def _passo_a_passo(self):
        """Volta quando a quantidade de passos passa do limite, com o programa parado."""
        relato = self.relato
        registradores = self._registradores()
        while True:
            pc = registradores["pc"]
            if pc not in self.codigo:
                relato.passos.append(registradores)
                self._correr_ate_a_volta(registradores)
                registradores = self._registradores()
                continue
            if len(relato.passos) >= self.pedido.max_passos:
                relato.muitos = True
                return
            relato.passos.append(registradores)
            self._conferir(registradores)
            instrucao = self.codigo[pc]
            sinal = self._uma_instrucao(pc)
            registradores = self._registradores()
            if sinal != signal.SIGTRAP:
                self._cair(sinal, registradores)
            for numero in _vetores_mudados(instrucao):
                registradores[f"v{numero}"] = self._vetor(numero)

    def _correr_ate_a_volta(self, registradores):
        """O programa entrou em uma função do C, ou voltou para ela: corre até ele estar de novo no código
        do aluno, sem anotar."""
        relato, pc = self.relato, registradores["pc"]
        if self.pedido.placa:
            self._excecao(registradores)
        veio_do_aluno = len(relato.passos) > 1 and relato.passos[-2]["pc"] in self.codigo
        if veio_do_aluno:
            if registradores["sp"] % 16:
                self._problema("desalinhada", registradores)
            passou_do_fim = relato.passos[-2]["pc"] == pc - 4 and not _e_salto(self.codigo[pc - 4])
            if passou_do_fim or not self._ler(pc, 4):
                self._cair(signal.SIGSEGV, registradores, com_detalhes=False)
        volta = [registradores["x30"]] if registradores["x30"] in self.codigo else []
        self._parar_em([*self.pedido.entradas, *volta])
        sinal = self._andar("c")
        if sinal != signal.SIGTRAP:
            self._cair(sinal, self._registradores())
        self._tirar(set(self.paradas))

    def _solto(self):
        """Sem anotar cada passo, mas ainda parando no fim e em cada pedido ao Linux."""
        chamadas = {endereco for endereco, instrucao in self.codigo.items() if _e_svc(instrucao)}
        if self.pedido.placa:
            self._parar_em(VETORES)
        else:
            self._parar_em(chamadas)
        if self.pedido.fim and self.relato.fim is None:
            self._parar_em([self.pedido.fim])
        # Se já está parado em cima de uma delas, ela não vale duas vezes.
        registradores = self._registradores()
        while True:
            pc = registradores["pc"]
            if pc in self.paradas:
                if self.pedido.placa and pc in VETORES:
                    self._excecao(registradores)
                self._conferir(registradores)
                self._tirar([pc])
                sinal = self._uma_instrucao(pc)
                if pc in chamadas and not self.pedido.placa:
                    self._parar_em([pc])
                if sinal != signal.SIGTRAP:
                    self._cair(sinal, self._registradores())
                registradores = self._registradores()
                if registradores["pc"] in self.paradas:
                    continue
            sinal = self._andar("c")
            if self.pedido.threads and sinal in FATAIS:
                # O outro thread costuma cair junto, e as respostas dos dois se misturam.
                self.relato.sinal = (sinal, 0, 0)
                self._problema("threads", {})
            registradores = self._registradores()
            if sinal != signal.SIGTRAP or registradores["pc"] not in self.paradas:
                self._cair(sinal, registradores)

    def _conferir(self, registradores):
        """Antes de cada instrução: chegou ao fim? É algo que o vigia não deixa passar?"""
        pc = registradores["pc"]
        instrucao = self.codigo.get(pc, 0)
        if pc == self.pedido.fim and self.relato.fim is None:
            self.relato.fim = {**registradores, **{f"v{n}": self._vetor(n) for n in range(32)}}
            self.relato.memoria = {endereco: self._ler(endereco, tamanho) for endereco, tamanho in self.pedido.memoria}
        if self.pedido.placa:
            return
        if _e_svc(instrucao) and registradores["x8"] not in CONHECIDAS:
            self._problema("chamada", registradores)
        if instrucao & 0xFFE0001F == 0xD4200000:  # brk
            self._cair(signal.SIGTRAP, registradores, com_detalhes=False)
        # O QEMU deixa passar, mas um processador de verdade derruba o programa.
        if _usa_a_pilha(instrucao) and registradores["sp"] % 16:
            self._problema("desalinhada", registradores)

    def _problema(self, nome, registradores):
        self.relato.problema = nome
        self.relato.registradores = registradores
        raise Acabou

    def _cair(self, sinal, registradores, com_detalhes=True):
        if sinal not in FATAIS:
            self._problema("tempo", registradores)
        detalhe = endereco = 0
        if com_detalhes:
            resposta = self._pedir("qXfer:siginfo:read::0,80")
            if resposta[:1] in b"lm":
                dados = re.sub(rb"}(.)", lambda m: bytes([m[1][0] ^ 0x20]), resposta[1:], flags=re.DOTALL)
                detalhe, endereco = struct.unpack_from("<i", dados, 8)[0], struct.unpack_from("<Q", dados, 16)[0]
        self.relato.sinal = int(sinal), detalhe, endereco
        self.relato.pilha = self._enderecos_na_pilha(registradores)
        self._problema("sinal", registradores)

    def _enderecos_na_pilha(self, registradores):
        """Os lugares do código do aluno para onde alguém ainda ia voltar. O primeiro costuma ser o x30."""
        lidos = self._ler(registradores["sp"], 8 * PILHA_LIDA)
        valores = [registradores["x30"], *(valor for (valor,) in struct.iter_unpack("<Q", lidos[: len(lidos) & ~7]))]
        return [valor for valor in valores if valor in self.codigo]

    def _excecao(self, registradores):
        """Na placa, uma queda é um salto para um endereço em que ninguém pôs nada."""
        numeros = self._numeros_dos_registradores()
        lidos = [int.from_bytes(bytes.fromhex(self._pedir(f"p{numeros[nome]:x}").decode()), "little") for nome in EXCECAO]
        if registradores["pc"] not in VETORES:
            lidos = [registradores["pc"], 0x21 << 26, registradores["pc"]]  # saltou para onde não há código
        self.relato.sinal = tuple(lidos)
        self._problema("excecao", registradores)

    def _numeros_dos_registradores(self):
        """O depurador os chama por número, e quem diz o número de cada um é um XML do QEMU."""
        achados, seguinte = {}, 0
        for arquivo in re.findall(r'href="([^"]+)"', self._ler_xml("target.xml")):
            for campos in re.findall(r"<reg ([^>]*)>", self._ler_xml(arquivo)):
                campos = dict(re.findall(r'(\w+)="([^"]*)"', campos))
                seguinte = int(campos.get("regnum", seguinte))
                achados[campos["name"]] = seguinte
                seguinte += 1
        return achados

    def _ler_xml(self, nome):
        texto = b""
        while True:
            resposta = self._pedir(f"qXfer:features:read:{nome}:{len(texto):x},fff")
            texto += resposta[1:]
            if resposta[:1] != b"m":
                return texto.decode()

    def _parar_no_meio(self):
        """Onde ele estava quando o tempo acabou? Em geral, no meio do laço que não termina."""
        self.relato.problema = "tempo"
        self.saida = self.saida[:LIMITE_SAIDA]
        try:
            if self.pedido.placa:
                self.soquete.sendall(b"\x03")
            else:
                self.processo.send_signal(SINAL_DE_PARADA)
            self._receber(time.monotonic() + 1)
            self.relato.registradores = self._registradores()
            self.relato.pilha = self._enderecos_na_pilha(self.relato.registradores)
        except (Acabou, Tempo, OSError):
            pass

    def _esvaziar(self):
        """O que ele escreveu antes de acabar e ainda não foi lido."""
        if self.relato.problema:
            self.processo.kill()
        prazo = time.monotonic() + 1
        while select.select([self.processo.stdout], [], [], max(0, prazo - time.monotonic()))[0]:
            pedaco = self.processo.stdout.read1(65536)
            if not pedaco or len(self.saida) > LIMITE_SAIDA:
                return
            self.saida += pedaco


# As instruções têm sempre 32 bits, e grupos de bits dizem de que família cada uma é.


def _e_svc(instrucao):
    return instrucao & 0xFFE0001F == 0xD4000001


def _e_salto(instrucao):
    return instrucao >> 26 & 0b111 == 0b101 and instrucao >> 24 not in (0xD4, 0xD5)


def _usa_a_pilha(instrucao):
    """Lê ou guarda em um endereço que sai do sp."""
    memoria = instrucao >> 27 & 1 and not instrucao >> 25 & 1
    literal = instrucao & 0x3B000000 == 0x18000000
    return memoria and not literal and instrucao >> 5 & 31 == 31


def _vetores_mudados(instrucao):
    """Os números dos registradores v que a instrução muda. Os x e w já vêm em todo passo."""
    destino = instrucao & 31
    if instrucao >> 27 & 1 and not instrucao >> 25 & 1:
        if not instrucao >> 26 & 1 or not instrucao >> 22 & 1:  # não é de vetor, ou guarda em vez de ler
            return []
        em_par = instrucao >> 28 & 0b11 == 0b10
        return [destino, instrucao >> 10 & 31] if em_par else [destino]
    if instrucao >> 25 & 0b111 != 0b111:
        return []
    para_x = instrucao & 0x5F20FC00 == 0x1E200000 and instrucao >> 16 & 0b111 in (0, 1, 4, 5, 6)
    para_x |= instrucao & 0xBFE0EC00 == 0x0E002C00  # umov e smov
    compara = instrucao & 0x5F203C00 == 0x1E202000
    return [] if compara or para_x else [destino]
