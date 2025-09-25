;; cooperative-tokens
;; SIP-010 compliant fungible token for housing cooperative shares
;; Manages tokenized ownership of housing cooperatives

;; SIP-010 trait implementation
;; (impl-trait 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE.sip-010-trait-ft-standard.sip-010-trait)

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_INVALID_COOPERATIVE (err u104))
(define-constant ERR_TOKEN_ALREADY_EXISTS (err u105))
(define-constant ERR_TRANSFER_FAILED (err u106))
(define-constant ERR_MINT_FAILED (err u107))
(define-constant ERR_BURN_FAILED (err u108))
(define-constant ERR_NOT_MEMBER (err u109))
(define-constant TOKEN_NAME "Cooperative Shares")
(define-constant TOKEN_SYMBOL "COOP")
(define-constant TOKEN_DECIMALS u6)
(define-constant TOKEN_MAX_SUPPLY u1000000000000) ;; 1 million tokens with 6 decimals

;; data vars
(define-data-var total-supply uint u0)
(define-data-var cooperative-token-count uint u0)

;; Token metadata for different cooperatives
(define-map cooperative-tokens
  uint ;; cooperative-id
  {
    name: (string-ascii 50),
    symbol: (string-ascii 10),
    total-issued: uint,
    max-supply: uint,
    created-at: uint,
    active: bool
  }
)

;; Token balances per cooperative per user
(define-map balances
  { cooperative-id: uint, owner: principal }
  uint
)

;; Total balances across all cooperatives for each user
(define-map user-total-balances
  principal
  uint
)

;; Token allowances for transfers
(define-map allowances
  { cooperative-id: uint, owner: principal, spender: principal }
  uint
)

;; Cooperative member registry
(define-map cooperative-members
  { cooperative-id: uint, member: principal }
  {
    is-member: bool,
    joined-at: uint,
    total-tokens: uint
  }
)

;; Transfer restrictions per cooperative
(define-map transfer-restrictions
  uint ;; cooperative-id
  {
    restricted: bool,
    only-members: bool,
    admin-approval: bool
  }
)

;; private functions
(define-private (get-balance-impl (cooperative-id uint) (owner principal))
  (default-to u0 (map-get? balances { cooperative-id: cooperative-id, owner: owner }))
)

(define-private (set-balance (cooperative-id uint) (owner principal) (amount uint))
  (begin
    (map-set balances { cooperative-id: cooperative-id, owner: owner } amount)
    (update-user-total-balance owner)
  )
)

(define-private (update-user-total-balance (user principal))
  (let ((current-total (default-to u0 (map-get? user-total-balances user))))
    ;; This is a simplified implementation - in practice you'd sum across all cooperatives
    (map-set user-total-balances user current-total)
  )
)

(define-private (is-member (cooperative-id uint) (user principal))
  (match (map-get? cooperative-members { cooperative-id: cooperative-id, member: user })
    member-info (get is-member member-info)
    false
  )
)

(define-private (can-transfer (cooperative-id uint) (from principal) (to principal) (amount uint))
  (let ((restrictions (map-get? transfer-restrictions cooperative-id))
        (from-balance (get-balance-impl cooperative-id from)))
    (and
      (>= from-balance amount)
      (> amount u0)
      (match restrictions
        restriction-data 
          (and
            (or (not (get restricted restriction-data)) (is-eq from CONTRACT_OWNER))
            (or (not (get only-members restriction-data)) (and (is-member cooperative-id from) (is-member cooperative-id to)))
          )
        true ;; No restrictions if not set
      )
    )
  )
)

;; public functions

;; Create tokens for a new cooperative
(define-public (create-cooperative-token (cooperative-id uint) (name (string-ascii 50)) 
                                        (symbol (string-ascii 10)) (max-supply uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-none (map-get? cooperative-tokens cooperative-id)) ERR_TOKEN_ALREADY_EXISTS)
    (asserts! (> max-supply u0) ERR_INVALID_AMOUNT)
    (asserts! (> (len name) u0) ERR_INVALID_COOPERATIVE)
    (asserts! (> (len symbol) u0) ERR_INVALID_COOPERATIVE)
    
    (map-set cooperative-tokens cooperative-id {
      name: name,
      symbol: symbol,
      total-issued: u0,
      max-supply: max-supply,
      created-at: stacks-block-height,
      active: true
    })
    
    (var-set cooperative-token-count (+ (var-get cooperative-token-count) u1))
    (ok true)
  )
)

;; Add member to cooperative
(define-public (add-cooperative-member (cooperative-id uint) (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? cooperative-tokens cooperative-id)) ERR_INVALID_COOPERATIVE)
    (asserts! (not (is-member cooperative-id member)) ERR_NOT_AUTHORIZED)
    
    (map-set cooperative-members { cooperative-id: cooperative-id, member: member } {
      is-member: true,
      joined-at: stacks-block-height,
      total-tokens: u0
    })
    
    (ok true)
  )
)

;; Mint tokens for a specific cooperative
(define-public (mint (cooperative-id uint) (recipient principal) (amount uint))
  (let ((token-info (unwrap! (map-get? cooperative-tokens cooperative-id) ERR_INVALID_COOPERATIVE))
        (current-balance (get-balance-impl cooperative-id recipient))
        (new-total-issued (+ (get total-issued token-info) amount)))
    
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (get active token-info) ERR_INVALID_COOPERATIVE)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= new-total-issued (get max-supply token-info)) ERR_MINT_FAILED)
    (asserts! (is-member cooperative-id recipient) ERR_NOT_MEMBER)
    
    ;; Update token info
    (map-set cooperative-tokens cooperative-id 
      (merge token-info { total-issued: new-total-issued })
    )
    
    ;; Update recipient balance
    (set-balance cooperative-id recipient (+ current-balance amount))
    
    ;; Update total supply
    (var-set total-supply (+ (var-get total-supply) amount))
    
    ;; Update member info
    (let ((member-info (unwrap! (map-get? cooperative-members { cooperative-id: cooperative-id, member: recipient }) ERR_NOT_MEMBER)))
      (map-set cooperative-members { cooperative-id: cooperative-id, member: recipient }
        (merge member-info { total-tokens: (+ (get total-tokens member-info) amount) })
      )
    )
    
    (print { action: "mint", cooperative-id: cooperative-id, recipient: recipient, amount: amount })
    (ok true)
  )
)

;; Burn tokens from a specific cooperative
(define-public (burn (cooperative-id uint) (amount uint))
  (let ((token-info (unwrap! (map-get? cooperative-tokens cooperative-id) ERR_INVALID_COOPERATIVE))
        (sender-balance (get-balance-impl cooperative-id tx-sender))
        (new-total-issued (- (get total-issued token-info) amount)))
    
    (asserts! (get active token-info) ERR_INVALID_COOPERATIVE)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    
    ;; Update token info
    (map-set cooperative-tokens cooperative-id 
      (merge token-info { total-issued: new-total-issued })
    )
    
    ;; Update sender balance
    (set-balance cooperative-id tx-sender (- sender-balance amount))
    
    ;; Update total supply
    (var-set total-supply (- (var-get total-supply) amount))
    
    (print { action: "burn", cooperative-id: cooperative-id, burner: tx-sender, amount: amount })
    (ok true)
  )
)

;; Transfer tokens within a cooperative
(define-public (transfer-cooperative (cooperative-id uint) (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (let ((sender-balance (get-balance-impl cooperative-id sender))
        (recipient-balance (get-balance-impl cooperative-id recipient)))
    
    (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    (asserts! (can-transfer cooperative-id sender recipient amount) ERR_TRANSFER_FAILED)
    
    ;; Update balances
    (set-balance cooperative-id sender (- sender-balance amount))
    (set-balance cooperative-id recipient (+ recipient-balance amount))
    
    (print { action: "transfer", cooperative-id: cooperative-id, sender: sender, recipient: recipient, amount: amount, memo: memo })
    (ok true)
  )
)

;; Set transfer restrictions for a cooperative
(define-public (set-transfer-restrictions (cooperative-id uint) (restricted bool) (only-members bool) (admin-approval bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? cooperative-tokens cooperative-id)) ERR_INVALID_COOPERATIVE)
    
    (map-set transfer-restrictions cooperative-id {
      restricted: restricted,
      only-members: only-members,
      admin-approval: admin-approval
    })
    
    (ok true)
  )
)

;; SIP-010 Standard Functions
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) ERR_NOT_AUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    ;; For SIP-010 compliance, we use cooperative-id 1 as default
    (transfer-cooperative u1 amount sender recipient memo)
  )
)

(define-read-only (get-name)
  (ok TOKEN_NAME)
)

(define-read-only (get-symbol)
  (ok TOKEN_SYMBOL)
)

(define-read-only (get-decimals)
  (ok TOKEN_DECIMALS)
)

(define-read-only (get-balance (owner principal))
  (ok (default-to u0 (map-get? user-total-balances owner)))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-token-uri)
  (ok (some "https://tokenized-housing-cooperatives.com/metadata.json"))
)

;; Additional read-only functions
(define-read-only (get-cooperative-balance (cooperative-id uint) (owner principal))
  (ok (get-balance-impl cooperative-id owner))
)

(define-read-only (get-cooperative-token-info (cooperative-id uint))
  (ok (map-get? cooperative-tokens cooperative-id))
)

(define-read-only (get-cooperative-member-info (cooperative-id uint) (member principal))
  (ok (map-get? cooperative-members { cooperative-id: cooperative-id, member: member }))
)

(define-read-only (get-transfer-restrictions (cooperative-id uint))
  (ok (map-get? transfer-restrictions cooperative-id))
)

(define-read-only (get-cooperative-token-count)
  (ok (var-get cooperative-token-count))
)
