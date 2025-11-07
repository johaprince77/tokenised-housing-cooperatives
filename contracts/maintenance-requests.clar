(define-constant STATUS-OPEN u0)
(define-constant STATUS-INPROGRESS u1)
(define-constant STATUS-CLOSED u2)

(define-constant PRIORITY-LOW u0)
(define-constant PRIORITY-MEDIUM u1)
(define-constant PRIORITY-HIGH u2)

(define-constant ERR-BAD-PRIORITY u300)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-NOT-REPORTER u401)
(define-constant ERR-CLOSED u410)

(define-data-var next-id uint u1)

(define-map requests
  { id: uint }
  {
    reporter: principal,
    title: (string-utf8 64),
    details: (string-utf8 256),
    status: uint,
    assignee: (optional principal),
    priority: uint,
  }
)

(define-read-only (get-next-id)
  (var-get next-id)
)

(define-read-only (get-request (id uint))
  (map-get? requests { id: id })
)

(define-read-only (get-assignee (id uint))
  (match (map-get? requests { id: id })
    req (get assignee req)
    none
  )
)

(define-read-only (get-priority (id uint))
  (match (map-get? requests { id: id })
    req (some (get priority req))
    none
  )
)

(define-public (create-request
    (title (string-utf8 64))
    (details (string-utf8 256))
  )
  (let ((id (var-get next-id)))
    (begin
      (map-set requests { id: id } {
        reporter: tx-sender,
        title: title,
        details: details,
        status: STATUS-OPEN,
        assignee: none,
        priority: PRIORITY-MEDIUM,
      })
      (var-set next-id (+ id u1))
      (ok id)
    )
  )
)

(define-public (update-status
    (id uint)
    (new-status uint)
  )
  (match (map-get? requests { id: id })
    req (if (is-eq (get reporter req) tx-sender)
      (if (is-eq (get status req) STATUS-CLOSED)
        (err ERR-CLOSED)
        (begin
          (map-set requests { id: id } {
            reporter: (get reporter req),
            title: (get title req),
            details: (get details req),
            status: new-status,
            assignee: (get assignee req),
            priority: (get priority req),
          })
          (ok true)
        )
      )
      (err ERR-NOT-REPORTER)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (set-assignee
    (id uint)
    (who principal)
  )
  (match (map-get? requests { id: id })
    req (if (is-eq (get reporter req) tx-sender)
      (if (is-eq (get status req) STATUS-CLOSED)
        (err ERR-CLOSED)
        (begin
          (map-set requests { id: id } {
            reporter: (get reporter req),
            title: (get title req),
            details: (get details req),
            status: (get status req),
            assignee: (some who),
            priority: (get priority req),
          })
          (ok true)
        )
      )
      (err ERR-NOT-REPORTER)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (unassign (id uint))
  (match (map-get? requests { id: id })
    req (if (is-eq (get reporter req) tx-sender)
      (if (is-eq (get status req) STATUS-CLOSED)
        (err ERR-CLOSED)
        (begin
          (map-set requests { id: id } {
            reporter: (get reporter req),
            title: (get title req),
            details: (get details req),
            status: (get status req),
            assignee: none,
            priority: (get priority req),
          })
          (ok true)
        )
      )
      (err ERR-NOT-REPORTER)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (set-priority
    (id uint)
    (p uint)
  )
  (match (map-get? requests { id: id })
    req (if (is-eq (get reporter req) tx-sender)
      (if (is-eq (get status req) STATUS-CLOSED)
        (err ERR-CLOSED)
        (if (or (is-eq p PRIORITY-LOW) (or (is-eq p PRIORITY-MEDIUM) (is-eq p PRIORITY-HIGH)))
          (begin
            (map-set requests { id: id } {
              reporter: (get reporter req),
              title: (get title req),
              details: (get details req),
              status: (get status req),
              assignee: (get assignee req),
              priority: p,
            })
            (ok true)
          )
          (err ERR-BAD-PRIORITY)
        )
      )
      (err ERR-NOT-REPORTER)
    )
    (err ERR-NOT-FOUND)
  )
)
