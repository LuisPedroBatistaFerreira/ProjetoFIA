;;;; projeto.lisp
;;;;
;;;; Codigo realizado com o auxilio de IA (Gemini e Claude), sendo o mesmo revisto.

;;; Construcao de caminhos com make-pathname e closure com let para guardar a pasta ao carregar ou compilar.
(let ((pasta (or *load-truename*
                 *compile-file-truename*
                 *default-pathname-defaults*)))
  (defun caminho-ficheiro (nome tipo)
    "Constroi o pathname para um ficheiro na pasta do projeto."
    (make-pathname :name nome :type tipo :defaults pasta)))

(load (caminho-ficheiro "procura" "LISP"))
(load (caminho-ficheiro "puzzle" "LISP"))

;;; Funcoes esperadas de puzzle.lisp:
;;;   (estado-tabuleiro estado) -> tabuleiro (lista de listas)
;;;   (estado-pecas estado) -> lista de pecas disponiveis
;;;   (numero-casas-livres tab) -> numero de casas com valor 0
;;;   (todas-jogadas-possiveis estado) -> jogadas possiveis a partir de estado
;;;   (no-solucaop no) -> T se o no for solucao, NIL caso contrario
;;;   (sucessores no foperadores) -> lista de nos filhos
;;;   (heuristica-base estado) -> h(x) = numero de casas livres
;;;   (heuristica-melhorada estado) -> h(x) da segunda heuristica do grupo

;;; Auxiliares para contagem de pecas e criacao de problema novo

(defun total-pecas-lista (pecas)
  "Soma as quantidades numa lista de pares (Peca Quantidade)."
  (apply #'+ (mapcar #'second pecas)))

(defun total-pecas-estado (estado)
  "Soma todas as quantidades de pecas disponiveis num estado."
  (total-pecas-lista (estado-pecas estado)))

(defun criar-linha-livre (colunas)
  "Cria uma lista com 'colunas' zeros."
  (if (<= colunas 0)
      nil
      (cons 0 (criar-linha-livre (- colunas 1)))))

(defun criar-tabuleiro-retangular (linhas colunas)
  "Cria um tabuleiro retangular com todas as casas livres (0)."
  (if (<= linhas 0)
      nil
      (cons (criar-linha-livre colunas)
            (criar-tabuleiro-retangular (- linhas 1) colunas))))

(defun adicionar-peca (peca quantidade lista)
  "Adiciona ou soma a quantidade de 'peca' numa lista de pares (Peca Quantidade)."
  (cond
    ((<= quantidade 0) lista)
    ((null lista) (list (list peca quantidade)))
    ((equal (car (car lista)) peca)
     (cons (list peca (+ (second (car lista)) quantidade))
           (cdr lista)))
    (t (cons (car lista) (adicionar-peca peca quantidade (cdr lista))))))

;;; Leitura do ficheiro problemas.dat.

(defun ler-problemas-stream (stream)
  "Le recursivamente todas as expressoes (estados) de um stream aberto."
  (let ((item (read stream nil :fim)))
    (if (eq item :fim)
        nil
        (cons item (ler-problemas-stream stream)))))

(defun ler-problemas (&optional (ficheiro (caminho-ficheiro "problemas" "dat")))
  "Le todos os problemas de problemas.dat como lista de estados."
  (cond
    ((null (probe-file ficheiro))
     (format t "~%ERRO: Ficheiro nao encontrado: ~A~%" (namestring ficheiro))
     nil)
    (t (with-open-file (stream ficheiro :direction :input)
         (ler-problemas-stream stream)))))

;;; Impressao de tabuleiros, problemas e resultados.

(defun escrever-linha-tabuleiro (linha &optional (stream t))
  "Escreve uma linha do tabuleiro (NIL aparece como espaco)."
  (cond
    ((null linha) (format stream "~%"))
    (t
     (format stream "~A " (if (null (car linha)) " " (car linha)))
     (escrever-linha-tabuleiro (cdr linha) stream))))

(defun escrever-tabuleiro (tabuleiro &optional (stream t))
  "Escreve todas as linhas de um tabuleiro no stream indicado."
  (cond
    ((null tabuleiro) nil)
    (t
     (escrever-linha-tabuleiro (car tabuleiro) stream)
     (escrever-tabuleiro (cdr tabuleiro) stream))))

(defun listar-problemas (problemas &optional (indice 1))
  "Apresenta os problemas disponiveis numerados a partir de 1."
  (if (null problemas)
      nil
      (let* ((est (car problemas))
             (tab (estado-tabuleiro est))
             (linhas (length tab))
             (colunas (if (null tab) 0 (length (car tab))))
             (n-pecas (total-pecas-estado est)))
        (format t "  ~2D - Tabuleiro ~Dx~D (~D casas livres) | Pecas: ~A (~D pecas)~%"
                indice
                linhas
                colunas
                (numero-casas-livres tab)
                (estado-pecas est)
                n-pecas)
        (listar-problemas (cdr problemas) (+ indice 1)))))

(defun nome-heuristica (fheur)
  "Devolve uma descricao legivel para a heuristica selecionada."
  (cond
    ((eq fheur 'heuristica-base) "Heuristica base h(x) = casas livres")
    ((eq fheur 'heuristica-melhorada) "Heuristica melhorada")
    (t (format nil "~A" fheur))))

(defun escrever-algoritmo (algoritmo parametro &optional (stream t))
  "Escreve o nome e parametro do algoritmo usado no stream indicado."
  (ecase algoritmo
    (bfs
     (format stream "Algoritmo: BFS (Procura em Largura)~%"))
    (dfs
     (format stream "Algoritmo: DFS (Procura em Profundidade | limite = ~A)~%" parametro))
    (a-asterisco
     (format stream "Algoritmo: A* (~A)~%" (nome-heuristica parametro)))))

(defun escrever-estatisticas (prof gerados expandidos tempo &optional (stream t))
  "Escreve as cinco estatisticas de desempenho no stream indicado."
  (let ((pen (if (null prof) 0.0 (penetrancia prof gerados)))
        (b-medio (if (null prof) 0.0 (fator-ramificacao prof gerados))))
    (format stream "Estatisticas:~%")
    (format stream "  Nos gerados: ~D~%" gerados)
    (format stream "  Nos expandidos: ~D~%" expandidos)
    (format stream "  Penetrancia: ~,6F~%" pen)
    (format stream "  Fator de ramificacao medio: ~,4F~%" b-medio)
    (format stream "  Tempo de execucao (s): ~,6F~%" tempo)))

(defun escrever-passos (estados jogadas &optional (n 1) (stream t))
  "Escreve cada jogada seguida do tabuleiro que resulta dela."
  (cond
    ((null jogadas) nil)
    (t
     (format stream "  Jogada ~D: ~A~%" n (car jogadas))
     (escrever-tabuleiro (estado-tabuleiro (car estados)) stream)
     (escrever-passos (cdr estados) (cdr jogadas) (+ n 1) stream))))

(defun escrever-relatorio (titulo-problema estado algoritmo parametro
                           execucao tempo &optional (stream t))
  "Escreve um registo completo de execucao e estatisticas num stream."
  (let* ((no-sol (first execucao))
         (gerados (second execucao))
         (expandidos (third execucao))
         (prof (if (null no-sol) nil (no-profundidade no-sol)))
         (jogadas (if (null no-sol) nil (caminho-jogadas no-sol))))
    (format stream "Problema: ~A~%" titulo-problema)
    (format stream "Pecas iniciais: ~A (~D pecas)~%"
            (estado-pecas estado)
            (total-pecas-estado estado))
    (format stream "Tabuleiro inicial:~%")
    (escrever-tabuleiro (estado-tabuleiro estado) stream)
    (escrever-algoritmo algoritmo parametro stream)
    (if (null no-sol)
        (format stream "Solucao: Nao existe solucao.~%")
        (format stream "Solucao (~D jogadas): ~A~%" prof jogadas)
        (escrever-passos (cdr (caminho-estados no-sol)) jogadas 1 stream))
    (escrever-estatisticas prof gerados expandidos tempo stream)))

(defun guardar-relatorio (ficheiro titulo-problema estado algoritmo parametro
                          execucao tempo &optional (modo :append))
  "Grava o relatorio no ficheiro indicado."
  (with-open-file (stream ficheiro
                          :direction :output
                          :if-exists modo
                          :if-does-not-exist :create)
    (escrever-relatorio titulo-problema estado algoritmo parametro execucao tempo stream)))

;;; Execucao modular dos algoritmos de procura

(defun executar-algoritmo (estado algoritmo parametro)
  "Executa BFS, DFS ou A* sobre 'estado'. Devolve (execucao tempo)."
  (let* ((inicio (get-internal-run-time))
         (execucao
          (ecase algoritmo
            (bfs
             (bfs #'no-solucaop
                  #'sucessores
                  #'todas-jogadas-possiveis
                  (list (cria-no estado))
                  nil))
            (dfs
             (dfs #'no-solucaop
                  #'sucessores
                  #'todas-jogadas-possiveis
                  (list (cria-no estado))
                  nil
                  parametro))
            (a-asterisco
             (a-asterisco #'no-solucaop
                          #'sucessores
                          #'todas-jogadas-possiveis
                          parametro
                          (list (cria-no estado 0 nil (funcall parametro estado)))
                          nil))))
         (tempo (tempo-execucao inicio)))
    (list execucao tempo)))

(defun correr-e-registar (titulo-problema estado algoritmo parametro ficheiro)
  "Executa o algoritmo, mostra no ecra e grava automaticamente no ficheiro."
  (let* ((res (executar-algoritmo estado algoritmo parametro))
         (execucao (first res))
         (tempo (second res)))
    (escrever-relatorio titulo-problema estado algoritmo parametro execucao tempo)
    (guardar-relatorio ficheiro titulo-problema estado algoritmo parametro execucao tempo)
    (format t "Resultado gravado em: ~A~%" (namestring ficheiro))
    res))

;;; Leitura e validacao de inputs do utilizador.

(defun ler-inteiro (mensagem minimo maximo)
  "Le um numero inteiro entre 'minimo' e 'maximo' (usar NIL para sem limite)."
  (format t "~A" mensagem)
  (let ((valor (read)))
    (cond
      ((and (integerp valor)
            (or (null minimo) (>= valor minimo))
            (or (null maximo) (<= valor maximo)))
       valor)
      (t
       (format t "Valor invalido. Tente novamente.~%")
       (ler-inteiro mensagem minimo maximo)))))

(defun ler-sim-nao (mensagem)
  "Le S ou N do utilizador e devolve T para S e NIL para N."
  (format t "~A (S/N): " mensagem)
  (let ((resp (read)))
    (cond
      ((or (eq resp 's) (eq resp 'sim)) t)
      ((or (eq resp 'n) (eq resp 'nao)) nil)
      (t
       (format t "Responda S ou N.~%")
       (ler-sim-nao mensagem)))))

(defun escolher-problema-ficheiro (problemas)
  "Mostra os problemas de problemas.dat e devolve (indice estado) escolhido."
  (format t "~%Problemas disponiveis em problemas.dat:~%")
  (listar-problemas problemas)
  (let ((escolha (ler-inteiro (format nil "Escolha o numero do problema (1-~D): "
                                      (length problemas))
                              1
                              (length problemas))))
    (list escolha (nth (- escolha 1) problemas))))

(defun peca-validap (tipo)
  "Devolve valor verdadeiro se 'tipo' for uma das pecas permitidas (I, L, P ou V)."
  (member tipo '(i l p v)))

(defun ler-pecas-novo-problema (&optional (pecas nil))
  "Permite inserir tipos de peca (I, L, P, V) e quantidades, aceitando repeticoes."
  (format t "Tipo de peca (I, L, P, V) ou FIM para terminar: ")
  (let ((tipo (read)))
    (cond
      ((eq tipo 'fim)
       (cond
         ((null pecas)
          (format t "Insira pelo menos uma peca.~%")
          (ler-pecas-novo-problema pecas))
         (t pecas)))
      ((peca-validap tipo)
       (let ((qtd (ler-inteiro (format nil "Quantidade da peca ~A (>= 1): " tipo) 1 nil)))
         (ler-pecas-novo-problema (adicionar-peca tipo qtd pecas))))
      (t
       (format t "Peca invalida. Use I, L, P, V ou FIM.~%")
       (ler-pecas-novo-problema pecas)))))

(defun definir-problema-novo ()
  "Le dimensoes e pecas para construir um novo problema retangular."
  (format t "~%*** Definir problema novo ***~%")
  (let* ((linhas (ler-inteiro "Numero de linhas (>= 1): " 1 nil))
         (colunas (ler-inteiro "Numero de colunas (>= 1): " 1 nil))
         (pecas (ler-pecas-novo-problema))
         (area (* linhas colunas))
         (casas-pecas (* 5 (total-pecas-lista pecas)))
         (estado (list (criar-tabuleiro-retangular linhas colunas) pecas)))
    (cond
      ((= area casas-pecas) estado)
      (t
       (format t "~%Aviso: o tabuleiro tem ~D casas e as pecas ocupam ~D casas (o problema nao tera solucao).~%"
               area casas-pecas)
       (if (ler-sim-nao "Quer continuar mesmo assim")
           estado
           (definir-problema-novo))))))

(defun ler-algoritmo ()
  "Devolve o simbolo do algoritmo escolhido (bfs, dfs ou a-asterisco)."
  (format t "~%Que algoritmo quer usar?~%")
  (format t "  1 - BFS (Procura em Largura)~%")
  (format t "  2 - DFS (Procura em Profundidade Limitada)~%")
  (format t "  3 - A*~%")
  (nth (- (ler-inteiro "Opcao (1-3): " 1 3) 1)
       '(bfs dfs a-asterisco)))

(defun ler-parametro-algoritmo (algoritmo estado)
  "Pede a profundidade limite (DFS) ou a heuristica (A*). NIL para BFS."
  (ecase algoritmo
    (bfs nil)
    (dfs
     (let* ((sugerido (total-pecas-estado estado))
            (valor (ler-inteiro
                    (format nil "Profundidade limite (sugerido = ~D; escreva 0 para usar ~D): "
                            sugerido sugerido)
                    0 nil)))
       (if (= valor 0) sugerido valor)))
    (a-asterisco
     (format t "~%Que heuristica quer usar?~%")
     (format t "  1 - Heuristica base: h(x) = numero de casas livres~%")
     (format t "  2 - Heuristica melhorada (puzzle.lisp)~%")
     (nth (- (ler-inteiro "Opcao (1-2): " 1 2) 1)
          '(heuristica-base heuristica-melhorada)))))

;;; Estudo comparativo automatico (todos os problemas e algoritmos)

(defun limpar-ficheiro-resultados (ficheiro)
  "Cria ou limpa o ficheiro de resultados com um cabecalho inicial."
  (with-open-file (stream ficheiro
                          :direction :output
                          :if-exists :supersede
                          :if-does-not-exist :create)
    (format stream "PROJETO 1~%")))

(defun executar-bateria-problema (indice estado incluir-bfs-grandes ficheiro)
  "Corre BFS, DFS, A* (H1) e A* (H2) para um problema e grava cada resultado."
  (let* ((titulo (format nil "Problema ~D (problemas.dat)" indice))
         (n-pecas (total-pecas-estado estado)))
    (if (or incluir-bfs-grandes (<= n-pecas 5))
        (correr-e-registar titulo estado 'bfs nil ficheiro)
        (format t "~%A saltar BFS no ~A (~D pecas).~%" titulo n-pecas))
    (correr-e-registar titulo estado 'dfs n-pecas ficheiro)
    (correr-e-registar titulo estado 'a-asterisco 'heuristica-base ficheiro)
    (correr-e-registar titulo estado 'a-asterisco 'heuristica-melhorada ficheiro)))

(defun executar-bateria-lista (problemas indice incluir-bfs-grandes ficheiro)
  "Percorre todos os problemas da lista e executa o estudo comparativo."
  (cond
    ((null problemas)
     (format t "~%Estudo comparativo concluido. Resultados em: ~A~%" (namestring ficheiro)))
    (t
     (executar-bateria-problema indice (car problemas) incluir-bfs-grandes ficheiro)
     (executar-bateria-lista (cdr problemas) (+ indice 1) incluir-bfs-grandes ficheiro))))

(defun menu-estudo-comparativo (ficheiro-estudo)
  "Prepara e executa a bateria completa sobre problemas.dat."
  (let ((problemas (ler-problemas)))
    (if (null problemas)
        nil
        (let ((incluir-bfs-grandes
               (ler-sim-nao "Incluir BFS em problemas com mais de 5 pecas (ex. F, pode demorar/esgotar memoria)")))
          (limpar-ficheiro-resultados ficheiro-estudo)
          (executar-bateria-lista problemas 1 incluir-bfs-grandes ficheiro-estudo)))))

;;; Ciclo da interface

(defun opcao-resolver-ficheiro (ficheiro-resultados)
  "Trata a opcao 1: escolhe um problema de problemas.dat e resolve-o."
  (let ((problemas (ler-problemas)))
    (if (null problemas)
        nil
        (let* ((sel (escolher-problema-ficheiro problemas))
               (indice (first sel))
               (estado (second sel))
               (alg (ler-algoritmo))
               (param (ler-parametro-algoritmo alg estado)))
          (correr-e-registar (format nil "Problema ~D (problemas.dat)" indice)
                             estado alg param ficheiro-resultados)))))

(defun opcao-problema-novo (ficheiro-resultados)
  "Trata a opcao 2: cria um problema retangular novo e resolve-o."
  (let* ((estado (definir-problema-novo))
         (tab (estado-tabuleiro estado))
         (titulo (format nil "Problema Novo ~Dx~D" (length tab) (length (car tab))))
         (alg (ler-algoritmo))
         (param (ler-parametro-algoritmo alg estado)))
    (correr-e-registar titulo estado alg param ficheiro-resultados)))

(defun menu-principal (ficheiro-resultados ficheiro-estudo)
  "Apresenta o menu principal e trata a escolha do utilizador."
  (format t "~%************************************************~%")
  (format t "              PENTAMINOS: PROJETO 1~%")
  (format t "************************************************~%")
  (format t "  1 - Resolver problema de problemas.dat~%")
  (format t "  2 - Definir e resolver problema novo~%")
  (format t "  3 - Executar estudo comparativo (problemas.dat)~%")
  (format t "  0 - Sair~%")
  (let ((opcao (ler-inteiro "Opcao: " 0 3)))
    (cond
      ((= opcao 0)
       (format t "A encerrar...~%"))
      (t
       (ecase opcao
         (1 (opcao-resolver-ficheiro ficheiro-resultados))
         (2 (opcao-problema-novo ficheiro-resultados))
         (3 (menu-estudo-comparativo ficheiro-estudo)))
       (menu-principal ficheiro-resultados ficheiro-estudo)))))

(defun iniciar ()
  "Ponto de entrada do programa."
  (menu-principal (caminho-ficheiro "resultados" "txt")
                  (caminho-ficheiro "estudo_comparativo" "txt")))
