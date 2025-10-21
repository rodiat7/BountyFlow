;; BountyFlow - Automated Bug Bounty Distribution System
;; Distributes security rewards based on severity levels

(define-constant ERR-FORBIDDEN (err u300))
(define-constant ERR-BAD-VALUE (err u301))
(define-constant ERR-CAPACITY-FULL (err u302))
(define-constant ERR-EMPTY-VAULT (err u303))
(define-constant ERR-INVALID-SEVERITY (err u304))

(define-constant PROGRAM-OWNER tx-sender)
(define-constant MAX-SEVERITY-LEVELS u6)

(define-map severity-levels
  { level-id: uint }
  {
    hunter: principal,
    reward-rate: uint,
    max-reward: uint,
    total-paid: uint,
    active: bool
  }
)

(define-data-var level-counter uint u0)
(define-data-var bounty-vault uint u0)
(define-data-var total-bounties uint u0)
(define-data-var claim-sequence uint u0)

(define-private (validate-rate (rate uint))
  (and (> rate u0) (<= rate u10000))
)

(define-read-only (fetch-level (level-id uint))
  (map-get? severity-levels { level-id: level-id })
)

(define-private (calc-reward (level-id uint) (vault-amount uint))
  (match (map-get? severity-levels { level-id: level-id })
    level
    (let
      (
        (rate (get reward-rate level))
        (max-val (get max-reward level))
        (computed (/ (* vault-amount rate) u10000))
      )
      (if (> computed max-val) max-val computed)
    )
    u0
  )
)

(define-private (pay-hunter (level-id uint) (vault-amount uint))
  (match (map-get? severity-levels { level-id: level-id })
    level
    (let
      (
        (hunter (get hunter level))
        (paid (get total-paid level))
        (reward (calc-reward level-id vault-amount))
      )
      (if (and (get active level) (> reward u0))
        (begin
          (map-set severity-levels
            { level-id: level-id }
            (merge level { total-paid: (+ paid reward) })
          )
          (match (as-contract (stx-transfer? reward tx-sender hunter))
            success (ok reward)
            error (err error)
          )
        )
        (ok u0)
      )
    )
    (ok u0)
  )
)

(define-private (process-claims (vault-amount uint))
  (let ((levels (var-get level-counter)))
    (begin
      (if (> levels u0) (try! (pay-hunter u1 vault-amount)) u0)
      (if (> levels u1) (try! (pay-hunter u2 vault-amount)) u0)
      (if (> levels u2) (try! (pay-hunter u3 vault-amount)) u0)
      (if (> levels u3) (try! (pay-hunter u4 vault-amount)) u0)
      (if (> levels u4) (try! (pay-hunter u5 vault-amount)) u0)
      (if (> levels u5) (try! (pay-hunter u6 vault-amount)) u0)
      (ok true)
    )
  )
)

(define-public (add-severity-level (hunter principal) (reward-rate uint) (max-reward uint))
  (let
    (
      (current (var-get level-counter))
      (new-level (+ current u1))
    )
    (asserts! (is-eq tx-sender PROGRAM-OWNER) ERR-FORBIDDEN)
    (asserts! (< current MAX-SEVERITY-LEVELS) ERR-CAPACITY-FULL)
    (asserts! (validate-rate reward-rate) ERR-INVALID-SEVERITY)
    (asserts! (> max-reward u0) ERR-BAD-VALUE)
    
    (map-set severity-levels
      { level-id: new-level }
      {
        hunter: hunter,
        reward-rate: reward-rate,
        max-reward: max-reward,
        total-paid: u0,
        active: true
      }
    )
    
    (var-set level-counter new-level)
    (ok new-level)
  )
)

(define-public (set-level-status (level-id uint) (active bool))
  (match (map-get? severity-levels { level-id: level-id })
    level
    (begin
      (asserts! (is-eq tx-sender PROGRAM-OWNER) ERR-FORBIDDEN)
      (map-set severity-levels
        { level-id: level-id }
        (merge level { active: active })
      )
      (ok true)
    )
    ERR-BAD-VALUE
  )
)

(define-public (fund-bounty-vault (amount uint))
  (begin
    (asserts! (> amount u0) ERR-BAD-VALUE)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-bounties (+ (var-get total-bounties) amount))
    (var-set bounty-vault (+ (var-get bounty-vault) amount))
    (ok amount)
  )
)

(define-public (process-bounty-claims)
  (let
    (
      (vault (var-get bounty-vault))
      (seq (+ (var-get claim-sequence) u1))
    )
    (asserts! (> vault u0) ERR-EMPTY-VAULT)
    (try! (process-claims vault))
    (var-set claim-sequence seq)
    (var-set bounty-vault u0)
    (ok seq)
  )
)

(define-read-only (program-stats)
  {
    severity-levels: (var-get level-counter),
    total-bounties: (var-get total-bounties),
    bounty-vault: (var-get bounty-vault),
    claim-sequence: (var-get claim-sequence)
  }
)

(define-read-only (all-severity-levels)
  (map fetch-level (list u1 u2 u3 u4 u5 u6))
)