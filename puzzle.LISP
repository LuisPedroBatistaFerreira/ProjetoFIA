(defun estado-teste ()
  (list (list(list 1 1 1 0)
        (list nil 1 1 0)
        (list nil 0 0 0))
        (list (list 'L 1) (list 'P 1) (list 'V 1))))

(defun tabuleiro-teste ()
  (car (estado-teste)))

(defun pecas-disponiveis (estado)
    (nth 1 estado)
)

(defun linha (pos tabuleiro)
   (nth (- pos 1) tabuleiro))

(defun coluna (pos tabuleiro)
  (mapcar #'(lambda (linha) (nth (- pos 1) linha)) tabuleiro))

(defun celula (x y tabuleiro)
  (nth (- x 1) (nth (- y 1) tabuleiro)))

(defun estado-tabuleiro (estado)
  (car estado))

(defun estado-pecas (estado)
  (car (cdr estado)))

(defun quantidade-peca (peca lista)
  (cond 
   ((null lista) 0)
   ((equal (car (car lista)) peca) (nth 1 (car lista)))
   (t (quantidade-peca peca (cdr lista)))
   )
)

(defun celula-validap (x y tabuleiro)
  (cond 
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
                               ((= (car linha ) 0) (list x y))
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

(defun casas-peca (peca orientacao linha coluna)
    (cond
        ((deslocamentos peca orientacao) (append (list (list linha coluna)) (mapcar #'(lambda (pos) 
                                                    (list (+ (nth 0 pos) linha)
                                                    (+ (nth 1 pos) coluna)))(deslocamentos peca orientacao))))
    (t nil)
    )
)

(defun testar-jogada (tabuleiro jogada)
     (let ((casa (primeira-casa-livre tabuleiro)))
      (eval (cons 'and (mapcar #'(lambda (pos) 
                                  (celula-livrep 
                                   (+ (car casa) (cadr pos)) 
                                   (+ (cadr casa) (car pos)) 
                                   tabuleiro))
                        jogada)))))

(defun testar-peca (tabuleiro peca)
 (apply #'append (mapcar #'(lambda (x) 
                            (cond 
                             ((testar-jogada tabuleiro x) (list (car peca) x)) 
                              (t nil))) 
                            (retornar-orientacoes (car peca))))
 )

(defun todas-jogadas-possiveis (estado)
    (apply #'append (mapcar #'(lambda (x) 
                                (let ((jogada (testar-peca (estado-tabuleiro estado) x)))
                                (cond
                                    ((null jogada) nil)
                                    (t (list jogada)))))

                                (pecas-disponiveis estado)))
)


(defun retornar-orientacoes (peca &optional (orientacoes (todas-orientacoes))) 
    (cond
        ((null orientacoes) nil)
        ((equal peca (car (car orientacoes))) (cdr (car orientacoes)))
        (t (retornar-orientacoes peca (cdr orientacoes)))
    )
)

(defun orientacoes-possiveis (estado)
    (apply #'append (mapcar #'(lambda (peca)
                        (cond
                           ((= 0 (nth 1 peca)) nil)
                           (t (retornar-orientacoes (car peca))))) (pecas-disponiveis estado)))
)

(defun tirar-peca (pecas peca)
    (cond
        ((null pecas) nil)
        ((equal peca (car (car pecas))) (append (list (list (car (car pecas)) (- (nth 1 (car pecas)) 1))) (cdr pecas)))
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
    (let* ((casa (primeira-casa-livre (estado-tabuleiro estado)))
            (tabuleiro-com-casa (substituir (car casa) (cadr casa) (estado-tabuleiro estado) 1)))
        (list (substituir-posicoes tabuleiro-com-casa (cadr jogada) casa) (tirar-peca (pecas-disponiveis estado) (car jogada)))))

(defun aplicar-todas-jogadas (estado)
    (mapcar #'(lambda (jogada) (aplicar-jogada estado jogada)) (todas-jogadas-possiveis estado)))

(defun solucaop (estado)
    (cond
        ((null estado) nil)
        ((= 0 (numero-casas-livres (estado-tabuleiro estado))) T)
        (t nil)
    )
)
