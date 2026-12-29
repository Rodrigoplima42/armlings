"""Descobre, pelo que o vigia viu, o que derrubou o programa e em que linha."""

import signal

PROIBIDO = 2  # o endereço existe, mas não para isto
PAGINA = 4096


def ler(relato, montado):
    """(tipo, mensagem, linha), ou None se o programa não caiu. A linha é 0 se não dá para saber."""
    registradores = relato.registradores
    aqui = registradores.get("pc", 0)
    match relato.problema:
        case "chamada":
            numero = registradores["x8"]
            return "chamada", f"o x8 tinha {numero}, e o svc pediu ao Linux algo que este curso não usa", montado.linha_de(aqui)
        case "desalinhada":
            linha = montado.linha_de(aqui) or _ultima_linha(relato, montado)
            return "desalinhada", f"o sp ficou em 0x{registradores['sp']:x}, que não é múltiplo de 16", linha
        case "excecao":
            return _na_placa(relato, montado)
        case "threads":
            return "threads", "o programa caiu enquanto os dois threads rodavam", 0
        case "sinal":
            pass
        case _:
            return None

    numero, detalhe, endereco = relato.sinal
    if not registradores:
        return "sinal", f"o programa foi encerrado pelo sinal {numero}", _ultima_linha(relato, montado)
    if not montado.linha_de(aqui):
        return _fora_do_codigo(aqui, relato, montado)
    linha = montado.linha_de(aqui)
    if numero == signal.SIGILL:
        return "instrucao", "o processador não conhece esta instrução", linha
    if numero == signal.SIGTRAP:
        return "parada", "o programa parou em um brk", linha
    return *_acesso(endereco, detalhe, registradores, montado), linha


def linha_do_laco(relato, montado):
    """A linha em que o programa estava, ou a que chamou a função do C em que ele estava."""
    aqui = relato.registradores.get("pc", 0)
    lugares = [aqui, *(volta - 4 for volta in relato.pilha)]
    return next((linha for linha in map(montado.linha_de, lugares) if linha), 0)


def _fora_do_codigo(aqui, relato, montado):
    ultima = _ultima_linha(relato, montado)
    if _passou_do_fim(aqui, montado):
        return "passou_do_fim", "o programa passou da última instrução e continuou andando", ultima
    if ultima and _tem_codigo(aqui, montado):
        return "dentro_do_c", "a função do C caiu com o que recebeu", ultima
    return "salto_perdido", f"o programa saltou para 0x{aqui:x}, onde não há código", ultima


def _passou_do_fim(aqui, montado):
    """Depois da última instrução podem vir os números que o montador guardou para um ldr com =."""
    ultima = max(montado.linhas, default=0)
    fim = max((fim for _, fim in montado.texto), default=0)
    return ultima < aqui <= fim


def _tem_codigo(endereco, montado):
    """Se o endereço está perto de alguma função que veio do C."""
    vizinhos = [e for e in montado.simbolos.values() if 0 <= endereco - e < 4 * PAGINA]
    return bool(vizinhos) and not montado.no_texto(max(vizinhos))


def _ultima_linha(relato, montado):
    """Quando o programa salta para longe do código, a instrução culpada é a última que rodou dentro dele."""
    linhas = (montado.linha_de(passo["pc"]) for passo in reversed(relato.passos))
    return next((linha for linha in linhas if linha), 0)


def _acesso(endereco, detalhe, registradores, montado):
    if endereco >= 1 << 48:
        return "endereco_impossivel", f"o endereço usado nesta linha, 0x{endereco:x}, não pode existir"
    if abs(endereco - registradores["sp"]) <= PAGINA and endereco > PAGINA:
        return "pilha_acabou", "a pilha acabou"
    if detalhe == PROIBIDO:
        if montado.no_texto(endereco):
            return "escreveu_no_codigo", "o programa tentou escrever em cima do próprio código"
        return "so_leitura", f"o endereço 0x{endereco:x} é só para leitura"
    if endereco < PAGINA:
        return "endereco_pequeno", f"o programa tentou usar o endereço {endereco}, que não existe"
    return "endereco_errado", f"o programa tentou usar o endereço 0x{endereco:x}, que não é dele"


def _na_placa(relato, montado):
    """O processador anota onde foi (elr), o que houve (esr) e o endereço envolvido (far)."""
    onde, motivo, endereco = relato.sinal
    linha = montado.linha_de(onde)
    match motivo >> 26:
        case 0x15:
            return "sem_linux", "o svc pediu ajuda, e nesta placa não há Linux para atender", linha or montado.linha_de(onde - 4)
        case 0x24 | 0x25:
            if motivo & 0x3F == 0x21:
                return "endereco_torto", f"o endereço 0x{endereco:x} não é múltiplo do tamanho lido", linha
            return "endereco_da_placa", f"o programa usou o endereço 0x{endereco:x}, em que a placa não tem nada", linha
        case 0x3C:
            return "parada", "o programa parou em um brk", linha
        case 0x20 | 0x21 | 0x22:
            return "salto_perdido", f"o programa saltou para 0x{onde:x}, onde não há código", 0
    if _passou_do_fim(onde, montado):
        return "passou_do_fim", "o programa passou da última instrução e continuou andando", montado.linhas[max(montado.linhas)]
    if not linha:
        return "salto_perdido", f"o programa saltou para 0x{onde:x}, onde não há código", 0
    return "instrucao", "o processador não conhece esta instrução", linha
