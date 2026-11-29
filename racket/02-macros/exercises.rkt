#lang racket
(provide (all-defined-out))

; Problem 1

(define fib
  (let ([memo (make-hash)])
       (lambda (x)
          (cond [(hash-has-key? memo (list x)) (hash-ref memo (list x))]
                [else (let ([res (begin (set! counter (add1 counter))
                                        (case x [(0 1) 1]
                                                [else (+ (fib (- x 1))
                                                         (fib (- x 2)))]))])
                           (hash-set! memo (list x) res)
                           res)]))))


; Problem 2

(define-syntax-rule (sumsquares x y)
  (let ((x* x) (y* y)) (+ (* x* x*) (* y* y*))))
