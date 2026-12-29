"""Colore os exemplos de código da teoria, como um editor faria."""

import re

from terminal import amarelo, ciano, magenta, verde
from valores import PARTES, VETORIAIS

INSTRUCOES = """
add adds adr adrp addv and ands asr b bl blr br brk bsl cbnz cbz ccmp cinc clz cmeq cmgt cmhi cmp cmn cneg cnt csel
cset csinc dmb dup eor eret fabd fabs fadd fcmp fcvt fcvtas fcvtns fcvtzs fdiv fmadd fmla fmov fmul fneg fsqrt fsub
hvc isb ld1 ldadd ldar ldaxr ldp ldr ldrb ldrh ldrsb ldrsh ldrsw ldxr lsl lsr madd mla mov movi movk movz mrs msr msub
mul mvn neg nop orr ret rev ror scvtf sdiv smax smin smull st1 stlr stlxr stp str strb strh stxr sub subs svc sxtb
sxtw swpa tbnz tbz tst ubfx udiv umov umull uxtb wfi
""".split()

# A ordem importa: dentro de um texto ou de um comentário, nada mais é colorido.
CODIGO = re.compile(
    r"""
    (?P<comentario>//.*|/\*.*?\*/)
    |(?P<texto>"[^"]*"|'[^']*')
    |(?P<rotulo>^\s*[.\w]+:)
    |(?P<palavra>(?<![\w.])(?:b\.\w\w|(?:"""
    + "|".join(INSTRUCOES)
    + r""")(?![\w.])|\.(?:text|data|bss|global|byte|hword|word|quad|ascii|asciz|skip|balign|equ|double|single)\b))
    |(?P<registrador>\b(?:v\d+\.\d*[bhsd]|"""
    + "|".join(sorted([*PARTES, *VETORIAIS, "xzr", "wzr"], key=len, reverse=True))
    + r""")\b)
    |(?P<numero>\#?(?<![\w.])-?\d[\w.]*)
    """,
    re.VERBOSE,
)
CORES = {
    "comentario": verde,
    "texto": amarelo,
    "rotulo": str,
    "palavra": magenta,
    "registrador": ciano,
    "numero": amarelo,
}


def colorir(codigo):
    return CODIGO.sub(lambda parte: CORES[parte.lastgroup](parte[0]), codigo)
