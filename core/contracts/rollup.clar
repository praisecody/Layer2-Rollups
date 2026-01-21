;; Rollup Core Contract
;; Optimistic rollup with batch sequencing and challenge mechanism

(define-constant ERR-NOT-SEQUENCER (err u100))
(define-constant ERR-BATCH-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-FINALIZED (err u102))
(define-constant ERR-CHALLENGE-PERIOD-ACTIVE (err u103))
(define-constant ERR-INSUFFICIENT-BOND (err u104))

(define-map batches
  { batch-id: uint }
  {
    sequencer: principal,
    state-root: (buff 32),
    submission-height: uint,
    finalized: bool,
    challenged: bool
  }
)

(define-map withdrawals
  { withdrawal-id: uint }
  {
    user: principal,
    amount: uint,
    initiation-height: uint,
    completed: bool
  }
)

(define-data-var next-batch-id uint u0)
(define-data-var next-withdrawal-id uint u0)
(define-data-var sequencer principal tx-sender)
(define-data-var challenge-period uint u1008)
(define-data-var challenge-bond uint u1000)

(define-read-only (get-batch (batch-id uint))
  (map-get? batches { batch-id: batch-id })
)

(define-read-only (get-withdrawal (withdrawal-id uint))
  (map-get? withdrawals { withdrawal-id: withdrawal-id })
)

(define-read-only (is-batch-finalized (batch-id uint))
  (match (get-batch batch-id)
    batch (ok (get finalized batch))
    ERR-BATCH-NOT-FOUND
  )
)

(define-public (submit-batch (state-root (buff 32)))
  (let
    (
      (batch-id (var-get next-batch-id))
    )
    (asserts! (is-eq tx-sender (var-get sequencer)) ERR-NOT-SEQUENCER)
    
    (map-set batches
      { batch-id: batch-id }
      {
        sequencer: tx-sender,
        state-root: state-root,
        submission-height: stacks-block-height,
        finalized: false,
        challenged: false
      }
    )
    
    (var-set next-batch-id (+ batch-id u1))
    (ok batch-id)
  )
)

(define-public (finalize-batch (batch-id uint))
  (let
    (
      (batch (unwrap! (get-batch batch-id) ERR-BATCH-NOT-FOUND))
      (blocks-since-submission (- stacks-block-height (get submission-height batch)))
    )
    (asserts! (not (get finalized batch)) ERR-ALREADY-FINALIZED)
    (asserts! (>= blocks-since-submission (var-get challenge-period)) ERR-CHALLENGE-PERIOD-ACTIVE)
    (asserts! (not (get challenged batch)) ERR-CHALLENGE-PERIOD-ACTIVE)
    
    (map-set batches
      { batch-id: batch-id }
      (merge batch { finalized: true })
    )
    
    (ok true)
  )
)

(define-public (initiate-withdrawal (amount uint))
  (let
    (
      (withdrawal-id (var-get next-withdrawal-id))
    )
    (map-set withdrawals
      { withdrawal-id: withdrawal-id }
      {
        user: tx-sender,
        amount: amount,
        initiation-height: stacks-block-height,
        completed: false
      }
    )
    
    (var-set next-withdrawal-id (+ withdrawal-id u1))
    (ok withdrawal-id)
  )
)

(define-public (complete-withdrawal (withdrawal-id uint))
  (let
    (
      (withdrawal (unwrap! (get-withdrawal withdrawal-id) ERR-BATCH-NOT-FOUND))
      (blocks-since-initiation (- stacks-block-height (get initiation-height withdrawal)))
    )
    (asserts! (is-eq tx-sender (get user withdrawal)) ERR-NOT-SEQUENCER)
    (asserts! (not (get completed withdrawal)) ERR-ALREADY-FINALIZED)
    (asserts! (>= blocks-since-initiation (var-get challenge-period)) ERR-CHALLENGE-PERIOD-ACTIVE)
    
    (map-set withdrawals
      { withdrawal-id: withdrawal-id }
      (merge withdrawal { completed: true })
    )
    
    (ok true)
  )
)

(define-public (update-sequencer (new-sequencer principal))
  (begin
    (asserts! (is-eq tx-sender (var-get sequencer)) ERR-NOT-SEQUENCER)
    (var-set sequencer new-sequencer)
    (ok true)
  )
)