(defun cria-no (estado &optional (g 0) (pai nil) (h 0) (jogada nil))
  "Cria um no de procura."
  (list estado g pai h jogada))

(defun no-estado (no)
  "Devolver o primeiro no (estado do puzzle)"
  (car no))

(defun no-profundidade (no)
  "Devolve o segundo elemento (no de jogadas realizadas)."
  (second no))

(defun no-pai (no)
  "Devolve o terceito no (o no anterior que gerou este)."
  (third no))

(defun no-h (no)
  "Devolve o quarto no (o valor da heuristica calculado para o estado)."
  (fourth no))

(defun no-jogada (no)
  "Devolve o quinto no (a jogada que levou o user ate aqui)."
  (fifth no))

(defun no-f (no)
  "Soma no-profunidade no com no-h no para dar o g + h ao A*"
  (+ (no-profundidade no) (no-h no)))

(defun sucessores (no foperadores)
  (mapcar #'(lambda (j)
              (cria-no (aplicar-jogada (no-estado no) j)
                       (+ 1 (no-profundidade no)) no 0 j))
          (funcall foperadores (no-estado no))))

(defun no-solucaop (no)
  (solucaop (no-estado no)))

;;; Funcoes auxiliares da procura

(defun limpar-nils (lista)
  "Remove os NIL devolvidos por operadores invalidos."
  (cond
    ((null lista) nil)
    ((null (car lista)) (limpar-nils (cdr lista)))
    (t (cons (car lista) (limpar-nils (cdr lista))))))

(defun no-existep (no lista)
  "Verifica se ja existe um no com o mesmo estado na lista."
  (cond
    ((null lista) nil)
    ((equal (no-estado (car lista)) (no-estado no)) t)
    (t (no-existep no (cdr lista)))))

(defun remover-existentes (novos abertos fechados)
  "Filtra sucessores cujo estado ja esteja em abertos ou fechados."
  (cond
    ((null novos) nil)
    ((or (no-existep (car novos) abertos)
         (no-existep (car novos) fechados))
     (remover-existentes (cdr novos) abertos fechados))
    (t (cons (car novos)
             (remover-existentes (cdr novos) abertos fechados)))))

(defun inserir-no (no lista)
  "Insere um no numa lista ordenada por f crescente."
  (cond
    ((null lista) (list no))
    ((<= (no-f no) (no-f (car lista))) (cons no lista))
    (t (cons (car lista) (inserir-no no (cdr lista))))))

(defun inserir-nos (novos lista)
  "Insere varios nos numa lista ordenada por f crescente."
  (cond
    ((null novos) lista)
    (t (inserir-nos (cdr novos) (inserir-no (car novos) lista)))))

(defun aplicar-heuristica (nos fheuristica)
  "Calcula e preenche o campo h de cada no usando a funcao heuristica."
  (mapcar #'(lambda (no)
              (cria-no (no-estado no)
                       (no-profundidade no)
                       (no-pai no)
                       (funcall fheuristica (no-estado no))
                       (no-jogada no)))
          nos))

(defun caminho-jogadas (no)
  "Devolve a lista de jogadas desde a raiz ate ao no solucao."
  (cond
    ((or (null no) (null (no-pai no))) nil)
    (t (append (caminho-jogadas (no-pai no)) (list (no-jogada no))))))

(defun caminho-estados (no)
  "Devolve a lista de estados desde a raiz ate ao no solucao."
  (cond
    ((null no) nil)
    (t (append (caminho-estados (no-pai no)) (list (no-estado no))))))


;;; Algoritmos de procura

;; Procura na largura (BFS)
(defun bfs (fsolucao fsucessores operadores abertos fechados
            &optional (gerados 1) (expandidos 0))
  "Tira o 1o no de abertos. Se for solucao, devolve logo. Senao, gera os filhos, limpa NILs e repetidos, e cola os novos no fim da fila (FIFO)"
  (cond
    ((null abertos) (list nil gerados expandidos))
    ((funcall fsolucao (car abertos)) (list (car abertos) gerados expandidos))
    (t (let* ((atual (car abertos))
              (resto (cdr abertos))
              (novos (remover-existentes
                      (limpar-nils (funcall fsucessores atual operadores))
                      resto
                      (cons atual fechados))))
         (bfs fsolucao
              fsucessores
              operadores
              (append resto novos)
              (cons atual fechados)
              (+ gerados (length novos))
              (+ expandidos 1))))))

;; Procura na profundidade (DFS)
(defun dfs (fsolucao fsucessores operadores abertos fechados profundidade
            &optional (gerados 1) (expandidos 0))
  "Testa sempre se o no atual e solucao, se ja bateu no limite e nao e solucao deita o no fora sem expandir.
   Quando expande, mete os filhos no inicio da pilha para ir logo ao primeiro ramo."
  (cond
    ((null abertos) (list nil gerados expandidos))
    ((funcall fsolucao (car abertos)) (list (car abertos) gerados expandidos))
    ((>= (no-profundidade (car abertos)) profundidade)
     (dfs fsolucao
          fsucessores
          operadores
          (cdr abertos)
          fechados
          profundidade
          gerados
          expandidos))
    (t (let* ((atual (car abertos))
              (resto (cdr abertos))
              (novos (remover-existentes
                      (limpar-nils (funcall fsucessores atual operadores))
                      resto
                      (cons atual fechados))))
         (dfs fsolucao
              fsucessores
              operadores
              (append novos resto)
              (cons atual fechados)
              profundidade
              (+ gerados (length novos))
              (+ expandidos 1))))))

;; Procura A*
(defun a-asterisco (fsolucao fsucessores operadores fheuristica abertos fechados
                  &optional (gerados 1) (expandidos 0))
  "Recebe fheuristica como argumento. Quando expande um no, calcula o h de cada filho com aplicar-heuristica
   e usa inserir-nos para colocar em abertos ordenados pelo menor f = g + h."
  (cond
    ((null abertos) (list nil gerados expandidos))
    ((funcall fsolucao (car abertos)) (list (car abertos) gerados expandidos))
    (t (let* ((atual (car abertos))
              (resto (cdr abertos))
              (sem-rep (remover-existentes
                        (limpar-nils (funcall fsucessores atual operadores))
                        resto
                        (cons atual fechados)))
              (novos (aplicar-heuristica sem-rep fheuristica)))
         (a-asterisco fsolucao
                    fsucessores
                    operadores
                    fheuristica
                    (inserir-nos (reverse novos) resto)
                    (cons atual fechados)
                    (+ gerados (length novos))
                    (+ expandidos 1))))))


;;; Metricas de desempenho

(defun penetrancia (profundidade gerados)
  "Calcula P = L / N."
  (cond
    ((<= gerados 0) 0.0)
    (t (float (/ profundidade gerados)))))

(defun soma-geometrica (b l)
  "Calcula 1 + b + b^2 + ... + b^l."
  (cond
    ((<= l 0) 1.0)
    (t (+ 1.0 (* b (soma-geometrica b (- l 1)))))))

(defun fator-ramificacao (l n &optional (inf 1.0) sup (erro 0.001))
  "Calcula o fator de ramificacao medio b* por bissecao."
  (cond
    ((or (<= l 0) (<= n 1)) 0.0)
    ((<= n (+ l 1)) 1.0)
    ((null sup) (fator-ramificacao l n inf (expt n (/ 1.0 l)) erro))
    ((< (- sup inf) erro) (/ (+ inf sup) 2.0))
    (t (let ((meio (/ (+ inf sup) 2.0)))
         (cond
           ((> (soma-geometrica meio l) n)
            (fator-ramificacao l n inf meio erro))
           (t
            (fator-ramificacao l n meio sup erro)))))))

(defun tempo-execucao (inicio)
  "Devolve o tempo decorrido em segundos desde inicio (get-internal-run-time)."
  (float (/ (- (get-internal-run-time) inicio)
            internal-time-units-per-second)))
