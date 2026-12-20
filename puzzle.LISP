(defun pecas-disponiveis (estado)
    (nth 1 estado)
)



(defun celula (x y tabuleiro)
  (nth (- x 1) (nth (- y 1) tabuleiro)))

(defun estado-tabuleiro (estado)
  (car estado))

(defun estado-pecas (estado)
  (car (cdr estado)))


(defun celula-validap (x y tabuleiro)
  (cond 
   ((or (< x 1) (< y 1)) nil)
   ((or (< (length (car tabuleiro)) x) (< (length tabuleiro) y)) nil)
   ((null (celula x y tabuleiro)) nil)
   (t T)
   )
)

(defun celula-livrep (x y tabuleiro)
  (cond
   ((not (celula-validap x y tabuleiro)) nil)
   ((= (celula x y tabuleiro) 1) nil)
   (t T)
   )
)

(defun substituir-posicao (x linha valor)
    (cond
        ((null linha) nil)
        ((= (- x 1) 0) (cons valor (cdr linha)))
        (t (cons (car linha) (substituir-posicao (- x 1) (cdr linha) valor)))
    )
)

(defun substituir (x y tabuleiro valor)
    (cond
        ((null tabuleiro) nil)
        ((= (- y 1) 0) (cons (substituir-posicao x (car tabuleiro) valor) (cdr tabuleiro)))
        (t (cons (car tabuleiro) (substituir x (- y 1) (cdr tabuleiro) valor)))
    )
)


(defun primeira-casa-livre (tabuleiro &optional (y 1))
     (labels ((linha-casa-livre (linha y &optional (x 1))
                              (cond 
                               ((null linha) nil)
                               ((equal (car linha ) 0) (list x y))
                               (t (linha-casa-livre (cdr linha) y (+ x 1)))
                              )
                             )) 
      (cond
       ((null tabuleiro) nil)
       ((linha-casa-livre (car tabuleiro) y))
       (t (primeira-casa-livre (cdr tabuleiro) (+ y 1)))
      ))
)

(defun numero-casas-livres (tabuleiro)
     (labels ((linha-casas-livres (linha)
                              (cond 
                               ((null linha) 0)
                               ((null (car linha)) (linha-casas-livres (cdr linha)))
                               ((= (car linha) 0) (+ 1 (linha-casas-livres (cdr linha))))
                               (t (linha-casas-livres (cdr linha)))
                              ))
                             )  
      (cond
       ((null tabuleiro) 0)
       (t (+ (linha-casas-livres (car tabuleiro)) (numero-casas-livres (cdr tabuleiro) )))
      ))
)

(defun todas-orientacoes ()
    (list
    (list 'I
          (list '(1 0) '(2 0) '(3 0) '(4 0))
          (list '(0 1) '(0 2) '(0 3) '(0 4)))
    (list 'L
          (list '(1 0) '(2 0) '(3 0) '(3 1))
          (list '(0 1) '(0 2) '(0 3) '(1 0))
          (list '(0 1) '(1 1) '(2 1) '(3 1))
          (list '(1 -3) '(1 -2) '(1 -1) '(1 0))
          (list '(1 0) '(2 0) '(3 -1) '(3 0))
          (list '(1 0) '(1 1) '(1 2) '(1 3))
          (list '(0 1) '(1 0) '(2 0) '(3 0))
          (list '(0 1) '(0 2) '(0 3) '(1 3)))
    (list 'P
          (list '(0 1) '(1 0) '(1 1) '(2 0))
          (list '(0 1) '(0 2) '(1 1) '(1 2))
          (list '(1 -1) '(1 0) '(2 -1) '(2 0))
          (list '(0 1) '(1 0) '(1 1) '(1 2))
          (list '(0 1) '(1 0) '(1 1) '(2 1))
          (list '(0 1) '(1 -1) '(1 0) '(1 1))
          (list '(1 0) '(1 1) '(2 0) '(2 1))
          (list '(0 1) '(0 2) '(1 0) '(1 1)))
    (list 'V
          (list '(1 0) '(2 0) '(2 1) '(2 2))
          (list '(0 1) '(0 2) '(1 0) '(2 0))
          (list '(0 1) '(0 2) '(1 2) '(2 2))
          (list '(1 0) '(2 -2) '(2 -1) '(2 0)))
    )
)

(defun deslocamentos (peca orientacao &optional (orientacoes (todas-orientacoes)))
    (cond
        ((null orientacoes) nil)
        ((and (equal peca (car (car orientacoes))) 
            (and (> orientacao 0)(<= orientacao (length (cdr (car orientacoes)))))) 
            (nth (- orientacao 1) (cdr (car orientacoes))))
        (t (deslocamentos peca orientacao (cdr orientacoes)))
    )
)

(defun testar-jogada (tabuleiro jogada &optional (casa (primeira-casa-livre tabuleiro)))
    (cond
        ((null jogada) T)
        ((not (celula-livrep (+ (car casa) (cadr (car jogada)))
                             (+ (cadr casa) (car (car jogada)))
                             tabuleiro)) nil)
        (t (testar-jogada tabuleiro (cdr jogada) casa))
    )
)

(defun testar-peca (tabuleiro peca &optional (orientacao 1)
                                   (casa (primeira-casa-livre tabuleiro)))
  "Devolve as jogadas (Peca Orientacao Linha Coluna) validas para 'peca'."
  (let ((desl (deslocamentos (car peca) orientacao)))
    (cond
      ((null desl) nil)
      ((testar-jogada tabuleiro desl casa)
       (cons (list (car peca) orientacao (cadr casa) (car casa))
             (testar-peca tabuleiro peca (+ orientacao 1) casa)))
      (t (testar-peca tabuleiro peca (+ orientacao 1) casa)))))

(defun todas-jogadas-possiveis (estado)
  (cond
    ((null (primeira-casa-livre (estado-tabuleiro estado))) nil)
    (t (apply #'append
              (mapcar #'(lambda (peca) (testar-peca (estado-tabuleiro estado) peca))
                      (pecas-disponiveis estado))))))

(defun tirar-peca (pecas peca)
 (cond
  ((null pecas) nil)
  ((equal peca (car (car pecas))) 
   (if (<= (second (car pecas)) 1)
    (cdr pecas)
    (cons (list peca (- (second (car pecas)) 1)) (cdr pecas))))
  (t (append (list (car pecas))(tirar-peca (cdr pecas) peca)))
 )
 )

(defun substituir-posicoes (tabuleiro jogada casa)
        (cond
            ((null jogada) tabuleiro)
            (t (substituir-posicoes
                (substituir 
                    (+ (car casa) (cadr (car jogada)))
                    (+ (cadr casa) (car (car jogada)))
                    tabuleiro
                    1)
                (cdr jogada) casa))
        )
)

(defun aplicar-jogada (estado jogada)
  (let* ((casa (list (fourth jogada) (third jogada)))
         (desl (deslocamentos (first jogada) (second jogada)))
         (tab (substituir (car casa) (cadr casa) (estado-tabuleiro estado) 1)))
    (list (substituir-posicoes tab desl casa)
          (tirar-peca (pecas-disponiveis estado) (first jogada)))))


(defun solucaop (estado)
    (cond
        ((null estado) nil)
        ((= 0 (numero-casas-livres (estado-tabuleiro estado))) T)
        (t nil)
    )
)

(defun heuristica-base (estado)
    (numero-casas-livres (estado-tabuleiro estado)))


(defun casas-livres-linha (linha y &optional (x 1))
    (cond
        ((null linha) nil)
        ((= (car linha) 0)
         (cons (list x y)
               (casas-livres-linha (cdr linha) y (+ x 1))))
        (t
         (casas-livres-linha (cdr linha) y (+ x 1)))
    )
)

(defun casas-livres (tabuleiro &optional (y 1))
    (cond
        ((null tabuleiro) nil)
        (t
         (append (casas-livres-linha (car tabuleiro) y)
                 (casas-livres (cdr tabuleiro) (+ y 1))))
    )
)

(defun vizinhap (casa1 casa2)
    (cond
        ((= (+ (abs (- (car casa1) (car casa2)))
               (abs (- (cadr casa1) (cadr casa2))))
            1)
         T)
        (t nil)
    )
)

(defun vizinhos-livres (casa livres)
    (cond
        ((null livres) nil)
        ((vizinhap casa (car livres))
         (cons (car livres)
               (vizinhos-livres casa (cdr livres))))
        (t
         (vizinhos-livres casa (cdr livres)))
    )
)

(defun retirar-casa (casa casas)
    (cond
        ((null casas) nil)
        ((equal casa (car casas))
         (cdr casas))
        (t
         (cons (car casas)
               (retirar-casa casa (cdr casas))))
    )
)

(defun retirar-casas (casas livres)
    (cond
        ((null casas) livres)
        (t
         (retirar-casas
             (cdr casas)
             (retirar-casa (car casas) livres)))
    )
)

(defun expandir-regiao (fronteira livres regiao)
    (cond
        ((null fronteira)
         (list regiao livres))
        (t
         (let* ((casa (car fronteira))
                (vizinhos (vizinhos-livres casa livres))
                (novas-livres (retirar-casas vizinhos livres)))
             (expandir-regiao
                 (append (cdr fronteira) vizinhos)
                 novas-livres
                 (append regiao (list casa)))))
    )
)

(defun regioes-livres (livres tabuleiro)
    (cond
        ((null livres) nil)
        (t
         (let* ((casa (car livres))
                (resultado (expandir-regiao
                             (list casa)
                             (cdr livres)
                             nil))
                (regiao (car resultado))
                (novas-livres (cadr resultado)))
             (cons regiao
                   (regioes-livres novas-livres tabuleiro))))
    )
)

(defun regioes-validasp (regioes)
    (cond
        ((null regioes) T)
        ((= 0 (mod (length (car regioes)) 5))
         (regioes-validasp (cdr regioes)))
        (t nil)
    )
)

(defun heuristica-melhorada (estado)
    (let* ((tab (estado-tabuleiro estado))
           (regioes (regioes-livres (casas-livres tab) tab)))
        (cond
            ((regioes-validasp regioes)
             (/ (numero-casas-livres tab) 5))
            (t 1000)
        )
    )
)
