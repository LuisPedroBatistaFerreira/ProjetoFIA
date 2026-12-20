---
title: "Manual de Utilizador — Projeto 1: Pentaminós"
subtitle: "Fundamentos de Inteligência Artificial · Escola Superior de Tecnologia de Setúbal · 2026/2027"
---

**Grupo:** [Luis Ferreira — nº202100293] · [Rodrigo Carneiro — nº202300904] \
**Docentes:** Prof. Joaquim Filipe · Eng. Filipe Mariano 

# 1. Objetivo do programa

O programa resolve puzzles de **pentaminós**: cobrir por completo uma região de um tabuleiro com peças de cinco quadrados, sem sobreposições e sem deixar casas por cobrir. Nesta versão do jogo usam-se apenas as peças **I, L, P e V**, que podem ser rodadas e refletidas e que podem repetir-se (cada problema indica quantas peças de cada tipo há para colocar).

O programa:

- resolve um problema à escolha com um de três algoritmos de procura (**BFS**, **DFS** e **A\***);
- mostra a solução, ou indica que o problema não tem solução;
- apresenta estatísticas de desempenho da procura (nós gerados e expandidos, penetrância, fator de ramificação médio e tempo de execução);
- grava automaticamente o resultado em ficheiro;
- executa um estudo comparativo com todos os problemas e algoritmos.

# 2. Como funciona, em resumo

Cada **problema** é definido por um tabuleiro e por um conjunto de peças. No tabuleiro, `0` é uma casa livre, `1` uma casa ocupada e `nil` uma posição fora da região. Em cada **jogada** coloca-se uma peça disponível, numa das suas orientações, com a casa de referência na primeira casa livre do tabuleiro (a primeira casa livre lendo por linhas, de cima para baixo e da esquerda para a direita).

Uma jogada escreve-se `(Peça Orientação Linha Coluna)`. Por exemplo, `(L 8 1 1)` coloca a peça L na orientação 8 com a casa de referência na linha 1, coluna 1. As orientações de cada peça (I: 2, L: 8, P: 8, V: 4) estão numeradas no Anexo A do enunciado do projeto.

A solução é a sequência de jogadas que cobre todo o tabuleiro. Por exemplo, a solução do Problema C (tabuleiro 3×5 com uma peça L, uma P e uma V) é:

```lisp
((L 8 1 1) (V 4 1 5) (P 8 2 1))
```

# 3. Instalação e arranque

**Requisitos:** um interpretador de Common Lisp (por exemplo, SBCL ou LispWorks).

**Ficheiros.** Os seguintes ficheiros têm de estar **na mesma pasta**:

| Ficheiro | Para que serve |
|---|---|
| `projeto.lisp` | Ficheiro principal: carrega os outros e trata da interação. |
| `procura.lisp` | Algoritmos de procura. |
| `puzzle.lisp` | Regras do jogo e heurísticas. |
| `problemas.dat` | Problemas disponíveis para resolver. |

Nota: no nosso ambiente estes ficheiros têm a extensão em maiúsculas (`.LISP`), que é a que o programa espera ao carregar. Em sistemas que distinguem maiúsculas de minúsculas (Linux, macOS) os nomes têm de coincidir.

**Arranque.** Inicie o Lisp, carregue o ficheiro principal e chame `iniciar`:

```lisp
(load "projeto.lisp")
(iniciar)
```

O programa carrega os restantes ficheiros a partir da pasta onde está o `projeto.lisp`, por isso funciona independentemente da pasta de trabalho do Lisp. Se tiver iniciado o Lisp noutra pasta, indique o caminho completo do ficheiro no `load`.

# 4. Utilização

## 4.1 Menu principal

Ao arrancar aparece o menu principal:

```
************************************************
              PENTAMINOS: PROJETO 1
************************************************
  1 - Resolver problema de problemas.dat
  2 - Definir e resolver problema novo
  3 - Executar estudo comparativo (problemas.dat)
  0 - Sair
Opcao:
```

Escreva o número da opção e prima Enter. Depois de cada operação o menu volta a aparecer; a opção `0` termina o programa. Se escrever um valor inválido, o programa avisa e volta a perguntar.

## 4.2 Opção 1: resolver um problema do ficheiro

O programa lista os problemas de `problemas.dat`, numerados pela sua posição no ficheiro, com as dimensões do tabuleiro, as casas livres e as peças:

```
Problemas disponiveis em problemas.dat:
   1 - Tabuleiro 2x5 (10 casas livres) | Pecas: ((L 2)) (2 pecas)
   2 - Tabuleiro 3x4 (10 casas livres) | Pecas: ((P 1) (V 1)) (2 pecas)
   3 - Tabuleiro 3x5 (15 casas livres) | Pecas: ((L 1) (P 1) (V 1)) (3 pecas)
   ...
Escolha o numero do problema (1-6):
```

Escolha o número do problema. Depois escolha o algoritmo:

```
Que algoritmo quer usar?
  1 - BFS (Procura em Largura)
  2 - DFS (Procura em Profundidade Limitada)
  3 - A*
Opcao (1-3):
```

- **BFS** não pede parâmetros.
- **DFS** pede a profundidade limite. O programa sugere o número de peças do problema, que é a profundidade da solução; escreva `0` para usar o valor sugerido.
- **A\*** pede a heurística: `1` para a heurística base (h = número de casas livres) ou `2` para a heurística melhorada (que deteta regiões livres onde já não é possível encaixar peças).

O programa executa a procura, mostra o resultado no ecrã e grava-o em `resultados.txt`.

## 4.3 Opção 2: definir um problema novo

O programa pede as dimensões do tabuleiro, que será um **retângulo com todas as casas livres**, e depois as peças:

```
*** Definir problema novo ***
Numero de linhas (>= 1): 2
Numero de colunas (>= 1): 5
Tipo de peca (I, L, P, V) ou FIM para terminar: L
Quantidade da peca L (>= 1): 2
Tipo de peca (I, L, P, V) ou FIM para terminar: FIM
```

Pode indicar o mesmo tipo mais do que uma vez (as quantidades somam-se) e tem de indicar pelo menos uma peça. Se a área do tabuleiro não for igual a 5 vezes o número de peças, o programa avisa que o problema não terá solução e pergunta se quer continuar (`S` ou `N`). Depois escolhe-se o algoritmo e os parâmetros, tal como na opção 1.

## 4.4 Opção 3: estudo comparativo

Executa, para **todos** os problemas de `problemas.dat`, os algoritmos BFS, DFS (com limite igual ao número de peças), A\* com a heurística base e A\* com a heurística melhorada, e grava tudo em `estudo_comparativo.txt` (o ficheiro é reescrito em cada estudo).

O BFS pode ser muito lento e consumir muita memória em problemas com muitas peças, por isso o programa pergunta se quer incluí-lo nos problemas com mais de 5 peças:

```
Incluir BFS em problemas com mais de 5 pecas (ex. F, pode demorar/esgotar memoria) (S/N):
```

Se responder `N`, nesses problemas o BFS é saltado e o programa avisa.

# 5. Informação necessária e produzida

## 5.1 Entrada (teclado e ficheiro)

Os valores pedidos pelo programa escrevem-se no teclado e confirmam-se com Enter: números inteiros, as letras `I`, `L`, `P`, `V`, a palavra `FIM` e `S`/`N`. As letras podem ser maiúsculas ou minúsculas.

O ficheiro `problemas.dat` contém os problemas, **uma lista por problema, uma a seguir à outra** (não uma lista de listas). Cada lista tem o formato `(tabuleiro peças)`, em que o tabuleiro é uma lista de linhas, com `0` para casa livre e `nil` para posição fora da região, e as peças são pares `(Peça Quantidade)`. Por exemplo, os problemas A e B:

```lisp
(
  ((0 0 0 0 0)
   (0 0 0 0 0))
  ((L 2))
)

(
  ((0 0 0 0)
   (nil 0 0 0)
   (nil 0 0 0))
  ((P 1) (V 1))
)
```

Para **acrescentar um problema** basta escrever outra lista no ficheiro; o seu número é a posição que ocupa. A área da região tem de ser igual a 5 vezes o número de peças. Depois de gravar o ficheiro, o novo problema aparece na listagem da opção 1 na execução seguinte.

## 5.2 Saída no ecrã e nos ficheiros

Cada execução escreve um relatório no ecrã e acrescenta-o ao `resultados.txt` (na opção 3, ao `estudo_comparativo.txt`). Exemplo, para o Problema C com BFS:

```
Problema: Problema 3 (problemas.dat)
Pecas iniciais: ((L 1) (P 1) (V 1)) (3 pecas)
Tabuleiro inicial:
0 0 0 0 0
0 0 0 0 0
0 0 0 0 0
Algoritmo: BFS (Procura em Largura)
Solucao (3 jogadas): ((L 8 1 1) (V 4 1 5) (P 8 2 1))
Estatisticas:
  Nos gerados: 42
  Nos expandidos: 41
  Penetrancia: 0.071429
  Fator de ramificacao medio: 3.0580
  Tempo de execucao (s): 0.000409
```

O tempo varia de máquina para máquina; os restantes valores são sempre os mesmos. No tabuleiro, `0` é uma casa livre, `1` uma casa ocupada e um espaço uma posição fora da região. Quando o problema não tem solução, a linha da solução diz «Nao existe solucao.» e as estatísticas de penetrância e fator de ramificação aparecem a 0.

**Significado das estatísticas:**

| Estatística | O que mede |
|---|---|
| Nós gerados / expandidos | Quanto trabalho fez a procura. Valores menores indicam uma procura mais eficiente. |
| Penetrância | Profundidade da solução a dividir pelos nós gerados. Quanto mais perto de 1, menos procura foi desperdiçada. |
| Fator de ramificação médio | Quantos sucessores, em média, cada nó tem. |
| Tempo de execução | Segundos de CPU gastos na procura. |
