---
title: "Manual Técnico — Projeto 1: Pentaminós"
subtitle: "Fundamentos de Inteligência Artificial · Escola Superior de Tecnologia de Setúbal · 2026/2027"
---

**Grupo:** [Luis Ferreira — nº202100293] · [Rodrigo Carneiro — nº202300294] \
**Docentes:** Prof. Joaquim Filipe · Eng. Filipe Mariano 

# 1. Introdução

Este documento descreve a implementação do Projeto 1 (Pentaminós) em Common Lisp: o algoritmo geral organizado por partes, os objetos (dados e procedimentos) que compõem o projeto, as opções técnicas e limitações, a análise crítica e comparativa dos resultados e a lista de requisitos não implementados.

O problema consiste em cobrir por completo uma região de um tabuleiro com peças I, L, P e V (que podem repetir-se e ser rodadas/refletidas), sem sobreposições. Cada problema é um estado inicial `(tabuleiro peças)` e a solução é a sequência de jogadas `(Peça Orientação Linha Coluna)` que o resolve, ou a indicação de que não existe solução.

# 2. Estrutura do programa

O programa está dividido em três ficheiros, mais o ficheiro de problemas:

| Ficheiro | Responsabilidade |
|---|---|
| `procura.lisp` | Algoritmos de procura (BFS, DFS, A\*), estrutura do nó, funções auxiliares e métricas de desempenho. |
| `puzzle.lisp` | Domínio do problema: representação do tabuleiro, operadores (jogadas), teste de solução e heurísticas. |
| `projeto.lisp` | Carrega os restantes ficheiros, lê/escreve ficheiros e trata da interação com o utilizador. |
| `problemas.dat` | Problemas A a F (e outros que se adicionem), como listas separadas, no formato do estado. |

Nota: no nosso ambiente os ficheiros têm a extensão `.LISP` em maiúsculas, que é a que o `projeto.lisp` usa no `load`. Todo o código-fonte foi escrito sem acentos, para evitar erros de descodificação de caracteres em ambientes com codificações diferentes.

Ficheiros produzidos pelo programa: `resultados.txt` (execuções individuais, em modo *append*) e `estudo_comparativo.txt` (estudo automático sobre todos os problemas, reescrito em cada execução).

# 3. Algoritmo geral, por partes

## 3.1 Representação do estado e do nó

O **estado** é uma lista de dois elementos: o tabuleiro e a lista de peças ainda disponíveis.

```lisp
( ((0 0 0 0) (nil 0 0 0) (nil 0 0 0))   ; tabuleiro: nil = fora da região, 0 = livre, 1 = ocupada
  ((P 1) (V 1)) )                        ; peças disponíveis: pares (Peça Quantidade)
```

Um par com quantidade 1 é removido da lista quando a peça é colocada (função `tirar-peca`), pelo que a lista nunca contém quantidades 0. O **nó** de procura é uma lista de cinco elementos:

```lisp
(estado  g  pai  h  jogada)
```

onde `g` é a profundidade (número de jogadas feitas), `pai` é o nó que o gerou, `h` o valor da heurística (0 nas procuras não informadas) e `jogada` a jogada que levou do pai a este nó. O caminho da solução recupera-se seguindo os ponteiros `pai` (`caminho-jogadas` e `caminho-estados`).

## 3.2 Operadores e regra da primeira casa livre

Uma jogada tem a forma `(Peça Orientação Linha Coluna)`. Existe um operador por cada combinação peça/orientação (22 no total: I 2, L 8, P 8, V 4), definido pela tabela de deslocamentos `(dl dc)` do Anexo A, guardada em `todas-orientacoes`.

A geração das jogadas segue a **regra da primeira casa livre**: a casa de referência da peça tem de coincidir com a primeira casa livre do tabuleiro (leitura por linhas, de cima para baixo e da esquerda para a direita). Assim:

1. `primeira-casa-livre` devolve a primeira casa com valor 0;
2. `testar-peca` percorre as orientações 1, 2, 3… de uma peça (até `deslocamentos` devolver `nil`) e, para cada uma, `testar-jogada` verifica que as 4 casas restantes estão dentro da região e livres (`celula-livrep`);
3. `todas-jogadas-possiveis` junta as jogadas válidas de todas as peças disponíveis. Se o tabuleiro não tem casas livres devolve `nil`.

Esta regra não elimina soluções e evita gerar o mesmo tabuleiro por ordens de colocação diferentes, o que reduz muito o espaço de estados. Um estado com casas livres mas sem jogadas possíveis é um beco sem saída (não tem sucessores e não é solução).

Uma nota sobre coordenadas: internamente as casas são pares `(x y)` = `(coluna linha)` (função `celula x y`), enquanto as jogadas usam `(Linha Coluna)`, como no enunciado. A conversão é feita em `testar-peca` (ao construir a jogada) e em `aplicar-jogada` (ao lê-la).

`aplicar-jogada` devolve o novo estado: marca a casa de referência e as 4 casas dos deslocamentos com 1 (`substituir-posicoes`) e retira uma unidade da peça usada. As funções são puramente funcionais: o tabuleiro é reconstruído e nunca alterado.

## 3.3 Sucessores e teste de solução

`sucessores` recebe um nó e a função de operadores; aplica cada jogada devolvida por `todas-jogadas-possiveis` ao estado do nó e cria os nós filhos com profundidade + 1, o nó atual como pai e a jogada correspondente. `no-solucaop` testa um nó e chama `solucaop`, que é verdadeira quando o tabuleiro já não tem casas livres. Como a área da região é sempre 5 vezes o número de peças, não ter casas livres implica que todas as peças foram colocadas.

## 3.4 Procura

Os três algoritmos recebem as funções do domínio como argumentos (`fsolucao`, `fsucessores`, `operadores`, e `fheuristica` no A\*), por isso a procura não depende do puzzle. Todos devolvem uma lista `(nó-solução nós-gerados nós-expandidos)`, em que o nó-solução é `nil` quando não existe solução. Todos são recursivos (de cauda) e sem efeitos laterais. Antes de acrescentar sucessores, `remover-existentes` descarta os que repetem o estado de um nó já em abertos ou fechados.

| Algoritmo | Lista de abertos | Notas |
|---|---|---|
| BFS | Fila FIFO: novos nós no fim (`append resto novos`). | Completa; memória exponencial. |
| DFS | Pilha LIFO: novos nós no início. | Com limite de profundidade. Um nó à profundidade-limite que não seja solução é descartado sem expandir. Usámos o número de peças como limite, que é a profundidade da solução. |
| A\* | Lista ordenada por f = g + h (`inserir-no`, `inserir-nos`). | O h de cada filho é calculado por `aplicar-heuristica`, a partir da função recebida. |

Desempate no A\*: em `inserir-no` um nó novo fica à frente dos nós já existentes com o mesmo f (comparação `<=`), e os filhos são inseridos por ordem inversa para que, entre irmãos com o mesmo f, se mantenha a ordem de geração. Na prática, os nós mais recentes são expandidos primeiro entre os empatados.

O teste de solução é feito quando o nó sai da lista de abertos e antes de ser expandido.

## 3.5 Heurísticas

As heurísticas são módulos independentes: o A\* recebe o símbolo da função como parâmetro e invoca-a com `funcall` sobre o estado. Podem assim ser trocadas ou retiradas sem alterar a procura.

**Heurística base — `heuristica-base`:** h(x) = c(x), o número de casas livres. Cada jogada ocupa 5 casas, logo c(x) diminui 5 por jogada e f = g + h diminui 4 por jogada. Com n peças, f = 5n − 4g.

**Heurística melhorada — `heuristica-melhorada`:** explora uma condição necessária para haver solução. Cada peça cobre 5 casas ligadas, portanto cada região de casas livres ligadas (em cruz, sem diagonais) tem de ter um número de casas múltiplo de 5. O cálculo faz-se em quatro passos:

1. `casas-livres` lista as coordenadas das casas com valor 0;
2. `regioes-livres` agrupa-as em regiões ligadas por flood fill (`expandir-regiao`, com `vizinhos-livres` e `retirar-casas`);
3. `regioes-validasp` verifica que todas as regiões têm tamanho múltiplo de 5;
4. se todas são válidas, h = c(x)/5 (o número de peças que faltam); caso contrário h = 1000, o que empurra o estado, que é um beco sem saída certo, para o fim da lista de abertos.

## 3.6 Métricas de desempenho

Para cada execução são calculadas, em `procura.lisp`, as cinco métricas exigidas:

- **Nós gerados** e **nós expandidos**: contadores acumulados pela procura. O nó inicial conta como gerado; os sucessores repetidos não são contados.
- **Penetrância** P = L / N, com L a profundidade da solução e N os nós gerados (`penetrancia`).
- **Fator de ramificação médio** b\*: solução de 1 + b + b² + … + b^L = N, obtida por bissecção entre 1 e N^(1/L), com erro de 0,001 (`fator-ramificacao`, `soma-geometrica`).
- **Tempo de execução**, em segundos, medido com `get-internal-run-time` (tempo de CPU) em `executar-algoritmo`.

## 3.7 Interface e ficheiros

O `projeto.lisp` implementa o menu principal (`menu-principal`, `iniciar`) com três opções: resolver um problema de `problemas.dat`, definir e resolver um problema novo (tabuleiro retangular livre e peças I, L, P, V com quantidades), e executar o estudo comparativo. `executar-algoritmo` corre o algoritmo escolhido e mede o tempo; `correr-e-registar` mostra o relatório no ecrã e grava-o em ficheiro (`escrever-relatorio`, `guardar-relatorio`). O estudo comparativo (`executar-bateria-lista`) corre BFS, DFS, A\* com a heurística base e A\* com a melhorada para todos os problemas do ficheiro; o BFS só é executado em problemas com mais de 5 peças se o utilizador o autorizar, por causa do tempo e da memória.

As leituras do utilizador (`ler-inteiro`, `ler-sim-nao`, `ler-pecas-novo-problema`) validam as entradas e repetem a pergunta enquanto forem inválidas. O caminho dos ficheiros é obtido com um *closure* (`caminho-ficheiro`) que guarda a pasta do projeto no momento do `load`, pelo que o programa funciona seja qual for a diretoria de trabalho.

# 4. Objetos do projeto

## 4.1 `procura.lisp`

| Função | Descrição |
|---|---|
| `cria-no`, `no-estado`, `no-profundidade`, `no-pai`, `no-h`, `no-jogada`, `no-f` | Construtor e seletores do nó; `no-f` = g + h. |
| `sucessores`, `no-solucaop` | Ligação ao domínio: geram os nós filhos e testam um nó (usam `aplicar-jogada` e `solucaop` do puzzle). |
| `limpar-nils` | Remove os `nil` de uma lista de sucessores. |
| `no-existep`, `remover-existentes` | Detetam e filtram estados repetidos em abertos/fechados. |
| `inserir-no`, `inserir-nos` | Inserção ordenada por f (A\*). |
| `aplicar-heuristica` | Preenche o h de uma lista de nós com a função heurística recebida. |
| `caminho-jogadas`, `caminho-estados` | Reconstrução do caminho a partir do nó solução. |
| `bfs`, `dfs`, `a-asterisco` | Algoritmos de procura. |
| `penetrancia`, `soma-geometrica`, `fator-ramificacao`, `tempo-execucao` | Métricas de desempenho. |

## 4.2 `puzzle.lisp`

| Função | Descrição |
|---|---|
| `estado-tabuleiro`, `estado-pecas`, `pecas-disponiveis` | Seletores do estado. |
| `celula`, `celula-validap`, `celula-livrep` | Acesso a uma casa e verificação de limites e disponibilidade. |
| `substituir-posicao`, `substituir`, `substituir-posicoes` | Construção funcional do novo tabuleiro. |
| `primeira-casa-livre`, `numero-casas-livres` | Primeira casa a 0 e contagem das casas livres (ignoram as casas `nil`). |
| `todas-orientacoes`, `deslocamentos` | Tabela das 22 orientações (Anexo A) e consulta dos deslocamentos de uma orientação. |
| `testar-jogada`, `testar-peca`, `todas-jogadas-possiveis` | Operadores: validação e geração das jogadas. |
| `tirar-peca`, `aplicar-jogada` | Efeito de uma jogada sobre o estado. |
| `solucaop` | O tabuleiro não tem casas livres. |
| `heuristica-base` | h = número de casas livres. |
| `casas-livres-linha`, `casas-livres`, `vizinhap`, `vizinhos-livres`, `retirar-casa`, `retirar-casas`, `expandir-regiao`, `regioes-livres`, `regioes-validasp`, `heuristica-melhorada` | Cálculo das regiões livres e segunda heurística. |

## 4.3 `projeto.lisp`

| Grupo | Funções |
|---|---|
| Caminhos | `caminho-ficheiro` (closure sobre a pasta do projeto). |
| Auxiliares de peças e problema novo | `total-pecas-lista`, `total-pecas-estado`, `criar-linha-livre`, `criar-tabuleiro-retangular`, `adicionar-peca`. |
| Leitura de `problemas.dat` | `ler-problemas`, `ler-problemas-stream`. |
| Escrita | `escrever-linha-tabuleiro`, `escrever-tabuleiro`, `listar-problemas`, `nome-heuristica`, `escrever-algoritmo`, `escrever-estatisticas`, `escrever-relatorio`, `guardar-relatorio`. |
| Execução | `executar-algoritmo`, `correr-e-registar`. |
| Entradas do utilizador | `ler-inteiro`, `ler-sim-nao`, `escolher-problema-ficheiro`, `peca-validap`, `ler-pecas-novo-problema`, `definir-problema-novo`, `ler-algoritmo`, `ler-parametro-algoritmo`. |
| Estudo comparativo | `limpar-ficheiro-resultados`, `executar-bateria-problema`, `executar-bateria-lista`, `menu-estudo-comparativo`. |
| Menu | `opcao-resolver-ficheiro`, `opcao-problema-novo`, `menu-principal`, `iniciar`. |

# 5. Resultados e análise

## 5.1 Metodologia

Cada problema do Anexo B (A a F) foi resolvido com BFS, DFS (limite = número de peças), A\* com `heuristica-base` (H1) e A\* com `heuristica-melhorada` (H2). Os valores foram obtidos em SBCL (Ubuntu 24), com uma execução por combinação, limite de 60 s e 3 GB de memória (120 s para o BFS do Problema F). Os nós gerados e expandidos, a penetrância e o fator de ramificação são determinísticos; os tempos dependem da máquina e são curtos (da ordem dos microssegundos aos milissegundos), pelo que devem ser lidos com cautela.

O número de soluções de cada problema foi confirmado com um solver independente, escrito de raiz com as mesmas regras: A tem 2 soluções, B tem 1, C tem 4, D tem 0 e E tem 16. Em particular, **o Problema D não tem solução** (um tabuleiro 4×5 com I, L, L e P).

## 5.2 Resultados

| Problema | Algoritmo | Solução | L | G | E | P | b* | t (s) |
|---|---|---|---|---|---|---|---|---|
| A · 2×5 · L2 | BFS | sim | 2 | 5 | 4 | 0.400000 | 1.5616 | 0.000042 |
| A · 2×5 · L2 | DFS | sim | 2 | 5 | 2 | 0.400000 | 1.5616 | 0.000025 |
| A · 2×5 · L2 | A* (H1) | sim | 2 | 5 | 2 | 0.400000 | 1.5616 | 0.000029 |
| A · 2×5 · L2 | A* (H2) | sim | 2 | 5 | 2 | 0.400000 | 1.5616 | 0.000080 |
| B · 3×4* · P1 V1 | BFS | sim | 2 | 4 | 3 | 0.500000 | 1.3032 | 0.000034 |
| B · 3×4* · P1 V1 | DFS | sim | 2 | 4 | 2 | 0.500000 | 1.3032 | 0.000026 |
| B · 3×4* · P1 V1 | A* (H1) | sim | 2 | 4 | 2 | 0.500000 | 1.3032 | 0.000026 |
| B · 3×4* · P1 V1 | A* (H2) | sim | 2 | 4 | 2 | 0.500000 | 1.3032 | 0.000032 |
| C · 3×5 · L1 P1 V1 | BFS | sim | 3 | 42 | 41 | 0.071429 | 3.0580 | 0.000409 |
| C · 3×5 · L1 P1 V1 | DFS | sim | 3 | 17 | 7 | 0.176471 | 2.1121 | 0.000095 |
| C · 3×5 · L1 P1 V1 | A* (H1) | sim | 3 | 17 | 7 | 0.176471 | 2.1121 | 0.000099 |
| C · 3×5 · L1 P1 V1 | A* (H2) | sim | 3 | 17 | 7 | 0.176471 | 2.1121 | 0.000133 |
| D · 4×5 · I1 L2 P1 | BFS | não existe | — | 150 | 150 | — | — | 0.001658 |
| D · 4×5 · I1 L2 P1 | DFS | não existe | — | 150 | 150 | — | — | 0.001572 |
| D · 4×5 · I1 L2 P1 | A* (H1) | não existe | — | 150 | 150 | — | — | 0.001617 |
| D · 4×5 · I1 L2 P1 | A* (H2) | não existe | — | 150 | 150 | — | — | 0.001901 |
| E · 5×5 · I1 L1 P2 V1 | BFS | sim | 5 | 858 | 857 | 0.005828 | 3.6197 | 0.031443 |
| E · 5×5 · I1 L1 P2 V1 | DFS | sim | 5 | 89 | 61 | 0.056180 | 2.1732 | 0.000735 |
| E · 5×5 · I1 L1 P2 V1 | A* (H1) | sim | 5 | 89 | 61 | 0.056180 | 2.1732 | 0.000761 |
| E · 5×5 · I1 L1 P2 V1 | A* (H2) | sim | 5 | 89 | 40 | 0.056180 | 2.1732 | 0.000904 |
| F · 6×10 · I3 L3 P3 V3 | BFS | não terminou (> 120 s) | — | — | — | — | — | — |
| F · 6×10 · I3 L3 P3 V3 | DFS | sim | 12 | 388 | 300 | 0.030928 | 1.5004 | 0.010430 |
| F · 6×10 · I3 L3 P3 V3 | A* (H1) | sim | 12 | 388 | 300 | 0.030928 | 1.5004 | 0.010613 |
| F · 6×10 · I3 L3 P3 V3 | A* (H2) | sim | 12 | 271 | 74 | 0.044280 | 1.4471 | 0.007597 |

Problema: letra · dimensões do tabuleiro · peças (\* = região irregular, com as casas (2,1) e (3,1) inválidas). L = profundidade da solução, G = nós gerados, E = nós expandidos, P = penetrância, b\* = fator de ramificação médio, t = tempo de CPU. «—» indica que não há solução (D) ou que a execução não terminou.

## 5.3 Análise crítica

**Todas as soluções têm o mesmo comprimento.** Como cada jogada coloca uma peça, a profundidade da solução é sempre o número de peças, e a otimalidade do caminho não distingue os algoritmos. O que se compara é o esforço para chegar à solução (ou para concluir que não existe).

**BFS.** É o que gera mais nós e o único cujo custo cresce de forma proibitiva. No Problema C gera 42 nós contra 17 dos restantes; no E, 858 contra 89 (cerca de 10 vezes mais), e a sua penetrância é a mais baixa (0,0058 no E). O fator de ramificação do BFS (3,62 no E) também é bem superior ao dos outros métodos (2,17). No Problema F o BFS não terminou em 120 s, o que mostra que a procura em largura não é prática para problemas com 12 peças.

**DFS e A\* com H1 comportam-se de forma idêntica.** Nos seis problemas, o DFS e o A\* com `heuristica-base` geram e expandem exatamente o mesmo número de nós (por exemplo, 388 e 300 no F). A razão está na própria heurística: com h = c(x), f = 5n − 4g decresce com a profundidade, pelo que o A\* expande sempre o nó mais profundo da lista, ou seja, faz uma procura em profundidade. A heurística base não distingue estados à mesma profundidade (todos têm o mesmo número de casas livres) e, portanto, o desempate pela ordem de geração é que decide, tal como no DFS. Isto responde à questão colocada no enunciado sobre em que medida H1 distingue estados: não distingue estados da mesma profundidade, apenas dá prioridade a estados mais avançados.

**H1 não é admissível.** Sobrestima o custo restante por um fator de 5 (o custo real é c(x)/5). Aqui isso não tem consequências na qualidade da solução, porque todos os caminhos têm o mesmo custo, mas faz o A\* perder a garantia habitual e, como se viu, degenera numa procura em profundidade.

**H2 reduz as expansões.** Nos problemas testados, a heurística melhorada nunca expande mais nós do que H1 e reduz o esforço quando existem becos sem saída detetáveis: no E expande 40 nós em vez de 61 (−34%); no F expande 74 em vez de 300 (−75%) e gera 271 em vez de 388 (−30%). Com H2, h = c(x)/5 é exatamente o número de jogadas que faltam nos estados com regiões válidas, pelo que f = g + h é constante (igual a n) e a ordem entre nós válidos é decidida pelo desempate; o ganho vem sobretudo do valor 1000, que adia os estados que já não têm solução. H2 é admissível: nunca sobrestima as jogadas que faltam, e o valor 1000 só é atribuído a estados que realmente não têm solução.

**Sem ganho em problemas pequenos.** Em A, B e C não há becos sem saída que a heurística consiga detetar e H1, H2 e DFS coincidem. No E, H2 expande menos nós, mas demora um pouco mais do que H1 (0,90 ms contra 0,76 ms): calcular as regiões livres em cada nó tem um custo que, nos problemas pequenos, supera a poupança. No F, onde a poupança é grande, H2 também é a mais rápida (7,6 ms contra 10,6 ms).

**Problema D, sem solução.** Os quatro métodos geram e expandem os mesmos 150 nós. Quando não há solução, qualquer algoritmo completo tem de esgotar o espaço de estados acessível, e uma heurística só pode alterar a *ordem* de expansão, não o conjunto. É por isso que H2 não traz vantagem neste caso, e o tempo é ligeiramente maior por causa do custo extra da heurística. Todos os métodos concluem corretamente que não existe solução.

**Penetrância e fator de ramificação.** A penetrância mede a fração de nós gerados que estão no caminho da solução; é máxima nos problemas triviais (0,40 em A) e desce com a dimensão do problema e com a quantidade de procura desperdiçada. Entre os métodos que terminaram no F, H2 tem a melhor penetrância (0,0443 contra 0,0309), coerente com ter gerado menos nós. O fator de ramificação segue o mesmo padrão: 1,45 no F com H2 contra 1,50 com DFS/H1.

**Limites.** Os problemas A a F são resolvidos em milissegundos, com exceção do BFS no F. Como abertos e fechados são listas, o custo cresce de forma aproximadamente quadrática com os nós gerados, o que limitaria problemas maiores mesmo com as procuras informadas. As melhorias naturais seriam estruturas de dados mais eficientes para a deteção de repetidos e uma heurística que também verifique se cada região de 5 casas é compatível com as peças disponíveis.
