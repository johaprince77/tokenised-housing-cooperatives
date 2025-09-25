;; housing-cooperative
;; A comprehensive smart contract for managing tokenised housing cooperatives
;; Handles property management, member governance, and cooperative operations

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_COOPERATIVE (err u101))
(define-constant ERR_ALREADY_MEMBER (err u102))
(define-constant ERR_NOT_MEMBER (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_VOTING_PERIOD_ENDED (err u107))
(define-constant ERR_VOTING_PERIOD_ACTIVE (err u108))
(define-constant ERR_INSUFFICIENT_VOTES (err u109))
(define-constant MIN_PROPOSAL_THRESHOLD u1000) ;; Minimum tokens needed to create proposal
(define-constant VOTING_PERIOD u1008) ;; ~1 week in blocks
(define-constant QUORUM_PERCENTAGE u51) ;; 51% quorum required

;; data maps and vars
(define-data-var cooperative-count uint u0)
(define-data-var proposal-count uint u0)

;; Cooperative registry
(define-map cooperatives
  uint ;; cooperative-id
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    property-address: (string-ascii 100),
    property-value: uint,
    total-shares: uint,
    created-at: uint,
    admin: principal,
    active: bool
  }
)

;; Member information
(define-map members
  { cooperative-id: uint, member: principal }
  {
    shares: uint,
    joined-at: uint,
    contributions: uint,
    active: bool
  }
)

;; Governance proposals
(define-map proposals
  uint ;; proposal-id
  {
    cooperative-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    proposer: principal,
    proposal-type: (string-ascii 20), ;; "maintenance", "budget", "policy", "membership"
    amount: uint, ;; Amount for financial proposals
    created-at: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    passed: bool
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool, ;; true for yes, false for no
    weight: uint, ;; voting weight based on shares
    cast-at: uint
  }
)

;; Financial records
(define-map financial-records
  { cooperative-id: uint, record-id: uint }
  {
    record-type: (string-ascii 20), ;; "contribution", "expense", "maintenance"
    amount: uint,
    description: (string-ascii 100),
    member: principal,
    timestamp: uint
  }
)

;; private functions
(define-private (is-member (cooperative-id uint) (member principal))
  (match (map-get? members { cooperative-id: cooperative-id, member: member })
    member-data (get active member-data)
    false
  )
)

(define-private (get-member-shares (cooperative-id uint) (member principal))
  (match (map-get? members { cooperative-id: cooperative-id, member: member })
    member-data (get shares member-data)
    u0
  )
)

(define-private (calculate-vote-weight (cooperative-id uint) (member principal))
  (get-member-shares cooperative-id member)
)

(define-private (has-sufficient-shares (cooperative-id uint) (member principal) (required uint))
  (>= (get-member-shares cooperative-id member) required)
)

;; public functions

;; Create a new housing cooperative
(define-public (create-cooperative (name (string-ascii 50)) (description (string-ascii 200)) 
                                  (property-address (string-ascii 100)) (property-value uint) 
                                  (total-shares uint))
  (let ((cooperative-id (+ (var-get cooperative-count) u1)))
    (asserts! (> (len name) u0) ERR_INVALID_COOPERATIVE)
    (asserts! (> property-value u0) ERR_INVALID_COOPERATIVE)
    (asserts! (> total-shares u0) ERR_INVALID_COOPERATIVE)
    
    (map-set cooperatives cooperative-id {
      name: name,
      description: description,
      property-address: property-address,
      property-value: property-value,
      total-shares: total-shares,
      created-at: stacks-block-height,
      admin: tx-sender,
      active: true
    })
    
    (var-set cooperative-count cooperative-id)
    (ok cooperative-id)
  )
)

;; Add member to cooperative
(define-public (add-member (cooperative-id uint) (member principal) (initial-shares uint))
  (let ((coop (unwrap! (map-get? cooperatives cooperative-id) ERR_INVALID_COOPERATIVE)))
    (asserts! (is-eq tx-sender (get admin coop)) ERR_NOT_AUTHORIZED)
    (asserts! (get active coop) ERR_INVALID_COOPERATIVE)
    (asserts! (not (is-member cooperative-id member)) ERR_ALREADY_MEMBER)
    (asserts! (> initial-shares u0) ERR_INVALID_COOPERATIVE)
    
    (map-set members { cooperative-id: cooperative-id, member: member } {
      shares: initial-shares,
      joined-at: stacks-block-height,
      contributions: u0,
      active: true
    })
    (ok true)
  )
)

;; Record member contribution
(define-public (record-contribution (cooperative-id uint) (amount uint) (description (string-ascii 100)))
  (let ((coop (unwrap! (map-get? cooperatives cooperative-id) ERR_INVALID_COOPERATIVE))
        (member-data (unwrap! (map-get? members { cooperative-id: cooperative-id, member: tx-sender }) ERR_NOT_MEMBER)))
    (asserts! (get active coop) ERR_INVALID_COOPERATIVE)
    (asserts! (get active member-data) ERR_NOT_MEMBER)
    (asserts! (> amount u0) ERR_INSUFFICIENT_BALANCE)
    
    ;; Update member contributions
    (map-set members { cooperative-id: cooperative-id, member: tx-sender } 
      (merge member-data { contributions: (+ (get contributions member-data) amount) })
    )
    
    (ok true)
  )
)

;; Create governance proposal
(define-public (create-proposal (cooperative-id uint) (title (string-ascii 100)) 
                               (description (string-ascii 300)) (proposal-type (string-ascii 20)) 
                               (amount uint))
  (let ((proposal-id (+ (var-get proposal-count) u1))
        (coop (unwrap! (map-get? cooperatives cooperative-id) ERR_INVALID_COOPERATIVE))
        (proposer-shares (get-member-shares cooperative-id tx-sender)))
    
    (asserts! (get active coop) ERR_INVALID_COOPERATIVE)
    (asserts! (is-member cooperative-id tx-sender) ERR_NOT_MEMBER)
    (asserts! (>= proposer-shares MIN_PROPOSAL_THRESHOLD) ERR_INSUFFICIENT_BALANCE)
    (asserts! (> (len title) u0) ERR_INVALID_COOPERATIVE)
    
    (map-set proposals proposal-id {
      cooperative-id: cooperative-id,
      title: title,
      description: description,
      proposer: tx-sender,
      proposal-type: proposal-type,
      amount: amount,
      created-at: stacks-block-height,
      voting-end: (+ stacks-block-height VOTING_PERIOD),
      votes-for: u0,
      votes-against: u0,
      executed: false,
      passed: false
    })
    
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (voter-weight (calculate-vote-weight (get cooperative-id proposal) tx-sender)))
    
    (asserts! (is-member (get cooperative-id proposal) tx-sender) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get voting-end proposal)) ERR_VOTING_PERIOD_ENDED)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    (asserts! (> voter-weight u0) ERR_INSUFFICIENT_BALANCE)
    
    ;; Record the vote
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } {
      vote: vote,
      weight: voter-weight,
      cast-at: stacks-block-height
    })
    
    ;; Update proposal vote counts
    (if vote
      (map-set proposals proposal-id 
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-weight) })
      )
      (map-set proposals proposal-id 
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-weight) })
      )
    )
    
    (ok true)
  )
)

;; Execute proposal (after voting period)
(define-public (execute-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (coop (unwrap! (map-get? cooperatives (get cooperative-id proposal)) ERR_INVALID_COOPERATIVE))
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (required-quorum (* (get total-shares coop) QUORUM_PERCENTAGE))
        (quorum-met (>= (* total-votes u100) required-quorum))
        (proposal-passed (and quorum-met (> (get votes-for proposal) (get votes-against proposal)))))
    
    (asserts! (> stacks-block-height (get voting-end proposal)) ERR_VOTING_PERIOD_ACTIVE)
    (asserts! (not (get executed proposal)) ERR_ALREADY_VOTED)
    (asserts! quorum-met ERR_INSUFFICIENT_VOTES)
    
    ;; Mark proposal as executed
    (map-set proposals proposal-id 
      (merge proposal { executed: true, passed: proposal-passed })
    )
    
    (ok proposal-passed)
  )
)

;; Read-only functions for data access
(define-read-only (get-cooperative (cooperative-id uint))
  (map-get? cooperatives cooperative-id)
)

(define-read-only (get-member-info (cooperative-id uint) (member principal))
  (map-get? members { cooperative-id: cooperative-id, member: member })
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-cooperative-count)
  (var-get cooperative-count)
)

(define-read-only (get-proposal-count)
  (var-get proposal-count)
)
