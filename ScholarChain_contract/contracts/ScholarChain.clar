;; title: ScholarChain
;; version: 1.0.0
;; summary: Academic achievement protocol with grant allocation logic
;; description: A decentralized protocol for tracking academic achievements and allocating grants to scholars

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-grant-closed (err u106))
(define-constant err-already-claimed (err u107))

;; data vars
(define-data-var total-grants uint u0)
(define-data-var total-scholars uint u0)

;; data maps
;; Scholar profile with their achievements
(define-map scholars
  { scholar: principal }
  {
    registered: bool,
    total-achievements: uint,
    reputation-score: uint,
    total-grants-received: uint
  }
)

;; Achievement records
(define-map achievements
  { scholar: principal, achievement-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    verified: bool,
    verifier: (optional principal),
    timestamp: uint,
    points: uint
  }
)

;; Grant programs
(define-map grants
  { grant-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    total-amount: uint,
    remaining-amount: uint,
    min-reputation: uint,
    max-allocation: uint,
    active: bool,
    creator: principal,
    created-at: uint
  }
)

;; Grant allocations to scholars
(define-map grant-allocations
  { grant-id: uint, scholar: principal }
  {
    amount: uint,
    claimed: bool,
    allocated-at: uint
  }
)

;; Track achievement counts per scholar
(define-map scholar-achievement-count
  { scholar: principal }
  { count: uint }
)

;; Authorized verifiers
(define-map authorized-verifiers
  { verifier: principal }
  { authorized: bool }
)

;; public functions

;; Register a new scholar
(define-public (register-scholar)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? scholars { scholar: caller })) err-already-exists)
    (map-set scholars
      { scholar: caller }
      {
        registered: true,
        total-achievements: u0,
        reputation-score: u0,
        total-grants-received: u0
      }
    )
    (var-set total-scholars (+ (var-get total-scholars) u1))
    (ok true)
  )
)

;; Submit an achievement (unverified initially)
(define-public (submit-achievement (title (string-ascii 100)) (description (string-ascii 500)) (points uint))
  (let
    (
      (caller tx-sender)
      (scholar-data (unwrap! (map-get? scholars { scholar: caller }) err-not-found))
      (achievement-count (default-to u0 (get count (map-get? scholar-achievement-count { scholar: caller }))))
      (new-count (+ achievement-count u1))
    )
    (asserts! (> points u0) err-invalid-amount)
    (map-set achievements
      { scholar: caller, achievement-id: achievement-count }
      {
        title: title,
        description: description,
        verified: false,
        verifier: none,
        timestamp: stacks-block-height,
        points: points
      }
    )
    (map-set scholar-achievement-count
      { scholar: caller }
      { count: new-count }
    )
    (ok achievement-count)
  )
)

;; Verify an achievement (only authorized verifiers)
(define-public (verify-achievement (scholar principal) (achievement-id uint))
  (let
    (
      (caller tx-sender)
      (achievement (unwrap! (map-get? achievements { scholar: scholar, achievement-id: achievement-id }) err-not-found))
      (scholar-data (unwrap! (map-get? scholars { scholar: scholar }) err-not-found))
      (is-authorized (default-to false (get authorized (map-get? authorized-verifiers { verifier: caller }))))
    )
    (asserts! (or is-authorized (is-eq caller contract-owner)) err-unauthorized)
    (asserts! (not (get verified achievement)) err-already-exists)

    ;; Update achievement as verified
    (map-set achievements
      { scholar: scholar, achievement-id: achievement-id }
      (merge achievement { verified: true, verifier: (some caller) })
    )

    ;; Update scholar's reputation and achievement count
    (map-set scholars
      { scholar: scholar }
      {
        registered: true,
        total-achievements: (+ (get total-achievements scholar-data) u1),
        reputation-score: (+ (get reputation-score scholar-data) (get points achievement)),
        total-grants-received: (get total-grants-received scholar-data)
      }
    )
    (ok true)
  )
)

;; Create a new grant program
(define-public (create-grant (name (string-ascii 100)) (description (string-ascii 500)) (total-amount uint) (min-reputation uint) (max-allocation uint))
  (let
    (
      (grant-id (var-get total-grants))
    )
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> max-allocation u0) err-invalid-amount)
    (asserts! (<= max-allocation total-amount) err-invalid-amount)

    ;; Transfer STX to contract for the grant
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))

    (map-set grants
      { grant-id: grant-id }
      {
        name: name,
        description: description,
        total-amount: total-amount,
        remaining-amount: total-amount,
        min-reputation: min-reputation,
        max-allocation: max-allocation,
        active: true,
        creator: tx-sender,
        created-at: stacks-block-height
      }
    )
    (var-set total-grants (+ grant-id u1))
    (ok grant-id)
  )
)

;; Allocate grant to a scholar (only grant creator or contract owner)
(define-public (allocate-grant (grant-id uint) (scholar principal) (amount uint))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
      (scholar-data (unwrap! (map-get? scholars { scholar: scholar }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (or (is-eq caller (get creator grant)) (is-eq caller contract-owner)) err-unauthorized)
    (asserts! (get active grant) err-grant-closed)
    (asserts! (>= (get reputation-score scholar-data) (get min-reputation grant)) err-unauthorized)
    (asserts! (<= amount (get max-allocation grant)) err-invalid-amount)
    (asserts! (<= amount (get remaining-amount grant)) err-insufficient-funds)
    (asserts! (is-none (map-get? grant-allocations { grant-id: grant-id, scholar: scholar })) err-already-exists)

    ;; Record allocation
    (map-set grant-allocations
      { grant-id: grant-id, scholar: scholar }
      {
        amount: amount,
        claimed: false,
        allocated-at: stacks-block-height
      }
    )

    ;; Update grant remaining amount
    (map-set grants
      { grant-id: grant-id }
      (merge grant { remaining-amount: (- (get remaining-amount grant) amount) })
    )

    (ok true)
  )
)

;; Claim allocated grant
(define-public (claim-grant (grant-id uint))
  (let
    (
      (allocation (unwrap! (map-get? grant-allocations { grant-id: grant-id, scholar: tx-sender }) err-not-found))
      (scholar-data (unwrap! (map-get? scholars { scholar: tx-sender }) err-not-found))
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
    )
    (asserts! (not (get claimed allocation)) err-already-claimed)

    ;; Transfer STX from contract to scholar
    (try! (as-contract (stx-transfer? (get amount allocation) tx-sender (unwrap-panic (some tx-sender)))))

    ;; Mark as claimed
    (map-set grant-allocations
      { grant-id: grant-id, scholar: tx-sender }
      (merge allocation { claimed: true })
    )

    ;; Update scholar's total grants received
    (map-set scholars
      { scholar: tx-sender }
      (merge scholar-data { total-grants-received: (+ (get total-grants-received scholar-data) (get amount allocation)) })
    )

    (ok (get amount allocation))
  )
)

;; Add authorized verifier (only contract owner)
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-verifiers
      { verifier: verifier }
      { authorized: true }
    )
    (ok true)
  )
)

;; Remove authorized verifier (only contract owner)
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-verifiers
      { verifier: verifier }
      { authorized: false }
    )
    (ok true)
  )
)

;; Close a grant (only grant creator or contract owner)
(define-public (close-grant (grant-id uint))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get creator grant)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (map-set grants
      { grant-id: grant-id }
      (merge grant { active: false })
    )
    (ok true)
  )
)

;; read only functions

;; Get scholar profile
(define-read-only (get-scholar (scholar principal))
  (ok (map-get? scholars { scholar: scholar }))
)

;; Get achievement details
(define-read-only (get-achievement (scholar principal) (achievement-id uint))
  (ok (map-get? achievements { scholar: scholar, achievement-id: achievement-id }))
)

;; Get grant details
(define-read-only (get-grant (grant-id uint))
  (ok (map-get? grants { grant-id: grant-id }))
)

;; Get grant allocation for a scholar
(define-read-only (get-allocation (grant-id uint) (scholar principal))
  (ok (map-get? grant-allocations { grant-id: grant-id, scholar: scholar }))
)

;; Check if verifier is authorized
(define-read-only (is-verifier-authorized (verifier principal))
  (ok (default-to false (get authorized (map-get? authorized-verifiers { verifier: verifier }))))
)

;; Get total number of grants
(define-read-only (get-total-grants)
  (ok (var-get total-grants))
)

;; Get total number of scholars
(define-read-only (get-total-scholars)
  (ok (var-get total-scholars))
)

;; Get scholar's achievement count
(define-read-only (get-scholar-achievement-count (scholar principal))
  (ok (default-to u0 (get count (map-get? scholar-achievement-count { scholar: scholar }))))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)
