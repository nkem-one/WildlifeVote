
;; title: WildlifeVote
;; version: 1.0.0
;; summary: A conservation democracy platform for protected area designation and habitat preservation
;; description: This contract enables stakeholders to propose, vote on, and establish protected wildlife areas through a democratic process

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-UNAUTHORIZED (err u102))
(define-constant ERR-INVALID-PROPOSAL (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-VOTING-CLOSED (err u105))
(define-constant ERR-INSUFFICIENT-STAKE (err u106))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u107))

(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks (assuming 10 min block time)
(define-constant MIN-STAKE u1000000) ;; Minimum STX required to create proposal (1 STX)
(define-constant QUORUM-THRESHOLD u51) ;; 51% participation required

;; data vars
;;
(define-data-var next-proposal-id uint u1)
(define-data-var total-registered-voters uint u0)

;; data maps
;;
;; Voter registration
(define-map registered-voters principal bool)
(define-map voter-stakes principal uint)

;; Proposal data structure
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    location: (string-ascii 200),
    area-size: uint, ;; in square meters
    created-at: uint,
    voting-end: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voters: uint,
    status: (string-ascii 20), ;; "active", "passed", "rejected", "implemented"
    stake-amount: uint
  }
)

;; Track who voted on what
(define-map proposal-votes { proposal-id: uint, voter: principal } bool)

;; Protected areas registry
(define-map protected-areas
  uint
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    size: uint,
    established-at: uint,
    proposal-id: uint
  }
)

;; public functions
;;

;; Register as a voter with stake
(define-public (register-voter (stake-amount uint))
  (begin
    (asserts! (>= stake-amount MIN-STAKE) ERR-INSUFFICIENT-STAKE)
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    (map-set registered-voters tx-sender true)
    (map-set voter-stakes tx-sender stake-amount)
    (var-set total-registered-voters (+ (var-get total-registered-voters) u1))
    (ok true)
  )
)

;; Create a new conservation proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (location (string-ascii 200))
  (area-size uint)
  (stake-amount uint))
  (let ((proposal-id (var-get next-proposal-id))
        (current-block block-height))
    (begin
      (asserts! (>= stake-amount MIN-STAKE) ERR-INSUFFICIENT-STAKE)
      (asserts! (default-to false (map-get? registered-voters tx-sender)) ERR-UNAUTHORIZED)
      (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))

      (map-set proposals proposal-id {
        proposer: tx-sender,
        title: title,
        description: description,
        location: location,
        area-size: area-size,
        created-at: current-block,
        voting-end: (+ current-block VOTING-PERIOD),
        yes-votes: u0,
        no-votes: u0,
        total-voters: u0,
        status: "active",
        stake-amount: stake-amount
      })

      (var-set next-proposal-id (+ proposal-id u1))
      (ok proposal-id)
    )
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR-NOT-FOUND))
        (voter-key { proposal-id: proposal-id, voter: tx-sender }))
    (begin
      ;; Check if voter is registered
      (asserts! (default-to false (map-get? registered-voters tx-sender)) ERR-UNAUTHORIZED)

      ;; Check if voting is still open
      (asserts! (<= block-height (get voting-end proposal)) ERR-VOTING-CLOSED)

      ;; Check if proposal is active
      (asserts! (is-eq (get status proposal) "active") ERR-PROPOSAL-NOT-ACTIVE)

      ;; Check if already voted
      (asserts! (is-none (map-get? proposal-votes voter-key)) ERR-ALREADY-VOTED)

      ;; Record the vote
      (map-set proposal-votes voter-key support)

      ;; Update vote counts
      (if support
        (map-set proposals proposal-id
          (merge proposal {
            yes-votes: (+ (get yes-votes proposal) u1),
            total-voters: (+ (get total-voters proposal) u1)
          }))
        (map-set proposals proposal-id
          (merge proposal {
            no-votes: (+ (get no-votes proposal) u1),
            total-voters: (+ (get total-voters proposal) u1)
          }))
      )

      (ok true)
    )
  )
)

;; Finalize a proposal (can be called by anyone after voting period ends)
(define-public (finalize-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR-NOT-FOUND)))
    (begin
      ;; Check if voting period has ended
      (asserts! (> block-height (get voting-end proposal)) ERR-VOTING-CLOSED)

      ;; Check if proposal is still active
      (asserts! (is-eq (get status proposal) "active") ERR-PROPOSAL-NOT-ACTIVE)

      ;; Calculate results
      (let ((total-votes (get total-voters proposal))
            (yes-votes (get yes-votes proposal))
            (no-votes (get no-votes proposal))
            (total-registered (var-get total-registered-voters)))

        ;; Check quorum (51% of registered voters must participate)
        (if (>= (* total-votes u100) (* total-registered QUORUM-THRESHOLD))
          ;; Quorum met, check if proposal passed
          (if (> yes-votes no-votes)
            ;; Proposal passed
            (begin
              (map-set proposals proposal-id (merge proposal { status: "passed" }))
              ;; Return stake to proposer
              (try! (as-contract (stx-transfer? (get stake-amount proposal) tx-sender (get proposer proposal))))
              (ok "passed")
            )
            ;; Proposal rejected
            (begin
              (map-set proposals proposal-id (merge proposal { status: "rejected" }))
              ;; Return stake to proposer
              (try! (as-contract (stx-transfer? (get stake-amount proposal) tx-sender (get proposer proposal))))
              (ok "rejected")
            )
          )
          ;; Quorum not met, proposal fails
          (begin
            (map-set proposals proposal-id (merge proposal { status: "rejected" }))
            ;; Return stake to proposer
            (try! (as-contract (stx-transfer? (get stake-amount proposal) tx-sender (get proposer proposal))))
            (ok "rejected")
          )
        )
      )
    )
  )
)

;; Implement a passed proposal (create protected area)
(define-public (implement-proposal (proposal-id uint) (area-name (string-ascii 100)))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR-NOT-FOUND)))
    (begin
      ;; Only contract owner can implement proposals
      (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)

      ;; Check if proposal passed
      (asserts! (is-eq (get status proposal) "passed") ERR-PROPOSAL-NOT-ACTIVE)

      ;; Create protected area entry
      (map-set protected-areas proposal-id {
        name: area-name,
        location: (get location proposal),
        size: (get area-size proposal),
        established-at: block-height,
        proposal-id: proposal-id
      })

      ;; Update proposal status
      (map-set proposals proposal-id (merge proposal { status: "implemented" }))

      (ok true)
    )
  )
)

;; Withdraw voter stake (for registered voters)
(define-public (withdraw-stake)
  (let ((stake (unwrap! (map-get? voter-stakes tx-sender) ERR-NOT-FOUND)))
    (begin
      (asserts! (default-to false (map-get? registered-voters tx-sender)) ERR-UNAUTHORIZED)

      ;; Remove voter registration
      (map-delete registered-voters tx-sender)
      (map-delete voter-stakes tx-sender)
      (var-set total-registered-voters (- (var-get total-registered-voters) u1))

      ;; Return stake
      (try! (as-contract (stx-transfer? stake tx-sender tx-sender)))
      (ok stake)
    )
  )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get protected area details
(define-read-only (get-protected-area (area-id uint))
  (map-get? protected-areas area-id)
)

;; Check if user is registered voter
(define-read-only (is-registered-voter (user principal))
  (default-to false (map-get? registered-voters user))
)

;; Get voter stake amount
(define-read-only (get-voter-stake (user principal))
  (map-get? voter-stakes user)
)

;; Check if user voted on proposal
(define-read-only (has-voted (proposal-id uint) (user principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: user }))
)

;; Get user's vote on proposal
(define-read-only (get-vote (proposal-id uint) (user principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: user })
)

;; Get total registered voters
(define-read-only (get-total-registered-voters)
  (var-get total-registered-voters)
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Get proposal voting status
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      status: (get status proposal),
      voting-ends: (get voting-end proposal),
      current-block: block-height,
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      total-voters: (get total-voters proposal),
      quorum-needed: (/ (* (var-get total-registered-voters) QUORUM-THRESHOLD) u100)
    })
    ERR-NOT-FOUND
  )
)

;; private functions
;;

