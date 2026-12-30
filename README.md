<p align="center">
  <img src="logo.svg" alt="armlings" width="520">
</p>

80 exercícios para aprender **Assembly ARM de 64 bits**, em português, para quem
nunca viu. Você conserta um arquivo, salva e vê o resultado na hora.

> [!IMPORTANT]
> - **Tudo aqui foi gerado por IA:** o código, os exercícios, as soluções, as
>   dicas, a teoria, a logo e este texto, com o Claude Code, da Anthropic. Pode
>   haver erros.
> - **Só funciona em Linux.** Não precisa ter um processador ARM: o QEMU faz o
>   papel dele.
> - **Inspirado no [rustlings](https://github.com/rust-lang/rustlings)**, os
>   exercícios de Rust que deram origem à ideia. Este projeto não é oficial nem
>   tem ligação com ele, nem com a Arm.

Assembly é o que o processador executa, escrito em palavras: uma linha para cada
instrução. Cada tipo de processador tem o seu, e o deste curso é o AArch64, também
chamado de ARM64: o dos celulares, do Raspberry Pi e dos Macs atuais.

O curso usa o montador do GNU e começa do zero, sem pedir que você conheça outra
linguagem. No meio há um projeto: um mini sistema que roda sozinho em uma placa,
sem Linux por baixo. No fim, uma parte avançada.

| Exercícios | Assunto |
|---|---|
| 1 a 6 | Registradores, tamanhos e o primeiro texto na tela |
| 7 a 14 | Contas e bits |
| 15 a 22 | Decisões e laços |
| 23 a 31 | Memória, listas e textos |
| 32 a 39 | Pilha, funções e recursão |
| 40 a 44 | Pedir coisas ao Linux: ler, gravar arquivos e receber argumentos |
| 45 a 48 | Assembly e C no mesmo programa |
| 49 a 60 | **Projeto: um mini sistema sem Linux**, montado peça por peça |
| 61 a 65 | Avançado: números com vírgula |
| 66 a 70 | Avançado: NEON, várias contas com uma instrução |
| 71 a 75 | Avançado: ler o que o gcc gera |
| 76 a 78 | Avançado: dois threads no mesmo lugar da memória |
| 79 e 80 | Avançado: estouro de buffer |

**Para ler ou imprimir:** a teoria deste curso também está em uma [apostila em PDF](https://github.com/Rodrigoplima42/buglings-curse/blob/main/pdf/apostila-assembly-arm.pdf), com desenhos. A numeração é a mesma dos exercícios.

## O que instalar

- QEMU, que faz o papel do processador e da placa ARM
- GCC para ARM, que também traz o montador e o ligador
- a biblioteca do C para ARM
- Python 3.12 ou mais novo, que faz o próprio armlings funcionar

Fedora:

```sh
sudo dnf install qemu-user-static-aarch64 qemu-system-aarch64 gcc-aarch64-linux-gnu \
    sysroot-aarch64-fc$(rpm -E %fedora)-glibc python3
```

Debian e Ubuntu:

```sh
sudo apt install qemu-user qemu-system-arm gcc-aarch64-linux-gnu libc6-dev-arm64-cross python3
```

## Como usar

```sh
git clone https://github.com/Rodrigoplima42/armlings.git
cd armlings
./armlings
```

Na primeira vez, ele abre contando o que é Assembly. Depois, abra no editor o
arquivo que aparece na tela, dentro de `exercicios/`, e salve: a tela se atualiza
sozinha.

A pasta `exercicios/` é criada na primeira vez que você roda. Ela e o seu
progresso ficam só no seu computador: o git ignora os dois.

| Tecla | O que faz |
|---|---|
| `d` | mostra uma dica e explica o erro |
| `e` | explica a teoria do exercício |
| `x` | mostra o programa em câmera lenta: cada instrução e o que ela mudou |
| `b` | mostra os bytes que cada linha virou |
| `u` | do 51 ao 60, com o exercício pronto, liga a placa com o seu sistema |
| `n` / `p` | vai para o próximo / pula |
| `l` | mostra a lista e vai para o exercício que você escolher |
| `r` / `t` | recomeça o exercício / o curso todo |
| `i` | mostra de novo a introdução desta parte |
| `s` | sai |

`./armlings ajuda` mostra os comandos que não precisam da tela, como
`./armlings passos 12`.

## O que ele faz além de montar e rodar

- **Avisos reprovam.** O que o montador só avisa, aqui conta como erro.
- **As quedas têm explicação.** Em vez de só "falha de segmentação", ele mostra a
  linha em que o programa caiu e o que costuma causar aquilo.
- **A pilha torta é percebida.** Um ARM de verdade derruba o programa quando o
  `sp` não é múltiplo de 16. O QEMU deixa passar, mas o armlings não.
- **Um laço sem fim é interrompido** depois de 3 segundos.
- **Um número errado no `x8` não faz estrago.** Se o seu código pede ao Linux algo
  que o curso não usa, o programa é parado antes.

Isso não é uma proteção completa: do 1 ao 48 e do 61 em diante, o programa roda
como um comum do seu computador.

Nos exercícios com dois threads, o resultado depende de quem chega antes. Por
isso eles só passam se derem certo três vezes seguidas.

## Como mexer no conteúdo

- `conteudo/originais`, `solucoes`, `dicas` e `teoria`: um arquivo por exercício.
- `conteudo/introducoes`: a tela que abre uma parte do curso, com o nome da pasta.
- `src/executor.py`: monta, liga e roda o exercício.
- `src/vigia.py`: acompanha o programa pelo depurador embutido no QEMU.
- `src/explicador.py` e `src/queda.py`: a explicação de cada erro e de cada queda.

No cabeçalho de cada exercício, estes blocos valem de verdade:

- `Saída esperada` e `Código de saída esperado`: o que o programa mostra e o
  número com que ele termina, que é 0 se nada for dito.
- `Registradores esperados no fim` e `Memória esperada no fim`: os valores quando
  o programa chega ao rótulo `fim`.
- `Entrada do programa` e `Argumentos do programa`: o que ele recebe. Na placa,
  `<apagar>` é a tecla de apagar.
- `O arquivo X` e `O arquivo X no fim`: um arquivo que já existe, e como ele
  precisa ficar.
- `O C que usa este arquivo`: o programa em C que chama as funções do exercício.

Depois de mudar algo, rode `./armlings validar`, ou `./armlings validar 12 13`
para conferir só alguns.

`logo.svg` e `icone.svg` são a logo, com e sem o nome.

## Licença

[MIT](LICENSE). Você pode usar, modificar e distribuir à vontade, mantendo o aviso
da licença. O projeto é entregue como está, sem nenhuma garantia, e o autor não
se responsabiliza por problemas causados pelo uso.
