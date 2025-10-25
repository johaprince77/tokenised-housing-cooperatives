;; Maintenance Request Registry (independent, no cross-contract calls)
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-NOT-REPORTER (err u100))
(define-constant ERR-EMPTY-TITLE (err u10))
(define-constant ERR-ALREADY-CLOSED (err u200))

(define-constant STATUS-OPEN u0)
(define-constant STATUS-INPROGRESS u1)
(define-constant STATUS-CLOSED u2)

(define-data-var next-id uint u1)

(define-map requests
  { id: uint }
  { reporter: principal, title: (string-utf8 64), details: (string-utf8 256), status: uint }
)

(define-read-only (get-next-id)
  (ok (var-get next-id))
)

(define-read-only (get-request (id uint))
  (ok (map-get? requests { id: id }))
)

(define-public (create-request (title (string-utf8 64)) (details (string-utf8 256)))
  (begin
    (if (is-eq (len title) u0)
        ERR-EMPTY-TITLE
        (let ((id (var-get next-id)))
          (map-set requests { id: id }
            { reporter: tx-sender, title: title, details: details, status: STATUS-OPEN })
          (var-set next-id (+ id u1))
          (ok id)
        )
    )
  )
)

(define-public (update-status (id uint) (new-status uint))
  (match (map-get? requests { id: id })
    req
      (begin
        (if (not (is-eq tx-sender (get reporter req)))
            ERR-NOT-REPORTER
            (if (is-eq (get status req) STATUS-CLOSED)
                ERR-ALREADY-CLOSED
                (if (or (is-eq new-status STATUS-INPROGRESS) (is-eq new-status STATUS-CLOSED))
                    (begin
                      (map-set requests { id: id }
                        { reporter: (get reporter req),
                          title: (get title req),
                          details: (get details req),
                          status: new-status })
                      (ok new-status)
                    )
                    (ok (get status req))
                )
            )
        )
      )
    ERR-NOT-FOUND
  )
)