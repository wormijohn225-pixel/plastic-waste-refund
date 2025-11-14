;; Plastic Waste Deposit Refund System
;; A blockchain-based solution for incentivizing proper plastic waste recycling

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-already-claimed (err u106))
(define-constant err-not-verified (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-paused (err u110))
(define-constant err-not-center (err u111))
(define-constant err-invalid-waste-type (err u112))
(define-constant err-invalid-quality (err u113))

;; Waste types
(define-constant waste-type-pet u1)
(define-constant waste-type-hdpe u2)
(define-constant waste-type-pvc u3)
(define-constant waste-type-ldpe u4)
(define-constant waste-type-pp u5)
(define-constant waste-type-ps u6)
(define-constant waste-type-other u7)

;; Quality grades
(define-constant quality-excellent u3)
(define-constant quality-good u2)
(define-constant quality-acceptable u1)

;; Deposit status
(define-constant status-active u1)
(define-constant status-verified u2)
(define-constant status-claimed u3)
(define-constant status-expired u4)

;; Configuration values
(define-data-var base-deposit-amount uint u1000000) ;; 1 STX in microstacks
(define-data-var reward-multiplier uint u20) ;; 20% bonus reward
(define-data-var quality-bonus uint u10) ;; Additional 10% for excellent quality
(define-data-var expiry-blocks uint u52560) ;; ~1 year in blocks
(define-data-var system-paused bool false)
(define-data-var total-deposits-count uint u0)
(define-data-var total-recycled-count uint u0)
(define-data-var total-deposits-value uint u0)
(define-data-var total-refunds-value uint u0)

;; Data maps
(define-map waste-deposits
  { waste-id: (string-ascii 64) }
  {
    depositor: principal,
    deposit-amount: uint,
    waste-type: uint,
    weight-grams: uint,
    registration-block: uint,
    expiry-block: uint,
    status: uint,
    verified-by: (optional principal),
    verification-block: (optional uint),
    quality-grade: (optional uint),
    refund-amount: (optional uint)
  }
)

(define-map user-statistics
  { user: principal }
  {
    total-deposits: uint,
    total-recycled: uint,
    total-claimed: uint,
    total-weight-grams: uint,
    total-rewards: uint,
    reputation-score: uint
  }
)

(define-map recycling-centers
  { center: principal }
  {
    name: (string-ascii 50),
    active: bool,
    verified-count: uint,
    total-weight-processed: uint,
    registration-block: uint,
    reputation: uint
  }
)

(define-map waste-type-rates
  { waste-type: uint }
  { rate-multiplier: uint }
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (calculate-deposit-amount (waste-type uint) (weight-grams uint))
  (let
    (
      (base-amount (var-get base-deposit-amount))
      (type-rate (default-to u100 (get rate-multiplier (map-get? waste-type-rates { waste-type: waste-type }))))
      (weight-factor (/ weight-grams u100))
    )
    (/ (* (* base-amount type-rate) weight-factor) u10000)
  )
)

(define-private (calculate-refund-amount (deposit-amount uint) (quality-grade uint))
  (let
    (
      (base-refund deposit-amount)
      (reward-bonus (/ (* deposit-amount (var-get reward-multiplier)) u100))
      (quality-bonus-amount (if (is-eq quality-grade quality-excellent)
                              (/ (* deposit-amount (var-get quality-bonus)) u100)
                              u0))
    )
    (+ base-refund (+ reward-bonus quality-bonus-amount))
  )
)

(define-private (update-user-stats (user principal) (weight uint) (is-claim bool))
  (let
    (
      (current-stats (default-to
        { total-deposits: u0, total-recycled: u0, total-claimed: u0, total-weight-grams: u0, total-rewards: u0, reputation-score: u0 }
        (map-get? user-statistics { user: user })
      ))
    )
    (if is-claim
      (map-set user-statistics { user: user }
        {
          total-deposits: (get total-deposits current-stats),
          total-recycled: (+ (get total-recycled current-stats) u1),
          total-claimed: (+ (get total-claimed current-stats) u1),
          total-weight-grams: (+ (get total-weight-grams current-stats) weight),
          total-rewards: (get total-rewards current-stats),
          reputation-score: (+ (get reputation-score current-stats) u10)
        }
      )
      (map-set user-statistics { user: user }
        {
          total-deposits: (+ (get total-deposits current-stats) u1),
          total-recycled: (get total-recycled current-stats),
          total-claimed: (get total-claimed current-stats),
          total-weight-grams: (+ (get total-weight-grams current-stats) weight),
          total-rewards: (get total-rewards current-stats),
          reputation-score: (get reputation-score current-stats)
        }
      )
    )
    true
  )
)

(define-private (update-center-stats (center principal) (weight uint))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers { center: center }) false))
    )
    (map-set recycling-centers { center: center }
      {
        name: (get name center-data),
        active: (get active center-data),
        verified-count: (+ (get verified-count center-data) u1),
        total-weight-processed: (+ (get total-weight-processed center-data) weight),
        registration-block: (get registration-block center-data),
        reputation: (+ (get reputation center-data) u5)
      }
    )
    true
  )
)

;; Read-only functions
(define-read-only (get-deposit-info (waste-id (string-ascii 64)))
  (map-get? waste-deposits { waste-id: waste-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-statistics { user: user })
)

(define-read-only (get-center-info (center principal))
  (map-get? recycling-centers { center: center })
)

(define-read-only (is-center-authorized (center principal))
  (match (map-get? recycling-centers { center: center })
    center-data (get active center-data)
    false
  )
)

(define-read-only (get-system-stats)
  {
    total-deposits: (var-get total-deposits-count),
    total-recycled: (var-get total-recycled-count),
    total-deposits-value: (var-get total-deposits-value),
    total-refunds-value: (var-get total-refunds-value),
    base-deposit: (var-get base-deposit-amount),
    reward-multiplier: (var-get reward-multiplier),
    paused: (var-get system-paused)
  }
)

(define-read-only (get-waste-type-rate (waste-type uint))
  (map-get? waste-type-rates { waste-type: waste-type })
)

(define-read-only (calculate-expected-refund (waste-id (string-ascii 64)) (quality-grade uint))
  (let
    (
      (deposit-data (unwrap! (map-get? waste-deposits { waste-id: waste-id }) err-not-found))
    )
    (ok (calculate-refund-amount (get deposit-amount deposit-data) quality-grade))
  )
)

(define-read-only (is-deposit-expired (waste-id (string-ascii 64)))
  (let
    (
      (deposit-data (unwrap! (map-get? waste-deposits { waste-id: waste-id }) err-not-found))
    )
    (ok (>= stacks-block-height (get expiry-block deposit-data)))
  )
)

;; Public functions
(define-public (register-deposit (waste-id (string-ascii 64)) (waste-type uint) (weight-grams uint))
  (let
    (
      (deposit-amount (calculate-deposit-amount waste-type weight-grams))
      (expiry-block (+ stacks-block-height (var-get expiry-blocks)))
    )
    (asserts! (not (var-get system-paused)) err-paused)
    (asserts! (is-none (map-get? waste-deposits { waste-id: waste-id })) err-already-exists)
    (asserts! (and (>= waste-type waste-type-pet) (<= waste-type waste-type-other)) err-invalid-waste-type)
    (asserts! (> weight-grams u0) err-invalid-amount)
    (asserts! (> deposit-amount u0) err-invalid-amount)
    
    (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))
    
    (map-set waste-deposits { waste-id: waste-id }
      {
        depositor: tx-sender,
        deposit-amount: deposit-amount,
        waste-type: waste-type,
        weight-grams: weight-grams,
        registration-block: stacks-block-height,
        expiry-block: expiry-block,
        status: status-active,
        verified-by: none,
        verification-block: none,
        quality-grade: none,
        refund-amount: none
      }
    )
    
    (update-user-stats tx-sender weight-grams false)
    (var-set total-deposits-count (+ (var-get total-deposits-count) u1))
    (var-set total-deposits-value (+ (var-get total-deposits-value) deposit-amount))
    
    (ok waste-id)
  )
)

(define-public (verify-recycling (waste-id (string-ascii 64)) (quality-grade uint))
  (let
    (
      (deposit-data (unwrap! (map-get? waste-deposits { waste-id: waste-id }) err-not-found))
      (refund-amount (calculate-refund-amount (get deposit-amount deposit-data) quality-grade))
    )
    (asserts! (not (var-get system-paused)) err-paused)
    (asserts! (is-center-authorized tx-sender) err-not-center)
    (asserts! (is-eq (get status deposit-data) status-active) err-invalid-status)
    (asserts! (and (>= quality-grade quality-acceptable) (<= quality-grade quality-excellent)) err-invalid-quality)
    
    (map-set waste-deposits { waste-id: waste-id }
      (merge deposit-data {
        status: status-verified,
        verified-by: (some tx-sender),
        verification-block: (some stacks-block-height),
        quality-grade: (some quality-grade),
        refund-amount: (some refund-amount)
      })
    )
    
    (update-center-stats tx-sender (get weight-grams deposit-data))
    (var-set total-recycled-count (+ (var-get total-recycled-count) u1))
    
    (ok true)
  )
)

(define-public (claim-refund (waste-id (string-ascii 64)))
  (let
    (
      (deposit-data (unwrap! (map-get? waste-deposits { waste-id: waste-id }) err-not-found))
      (refund-amount (unwrap! (get refund-amount deposit-data) err-not-verified))
    )
    (asserts! (not (var-get system-paused)) err-paused)
    (asserts! (is-eq (get depositor deposit-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status deposit-data) status-verified) err-not-verified)
    
    (try! (as-contract (stx-transfer? refund-amount tx-sender (get depositor deposit-data))))
    
    (map-set waste-deposits { waste-id: waste-id }
      (merge deposit-data { status: status-claimed })
    )
    
    (update-user-stats tx-sender (get weight-grams deposit-data) true)
    (var-set total-refunds-value (+ (var-get total-refunds-value) refund-amount))
    
    (ok refund-amount)
  )
)

(define-public (register-recycling-center (center principal) (name (string-ascii 50)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? recycling-centers { center: center })) err-already-exists)
    
    (map-set recycling-centers { center: center }
      {
        name: name,
        active: true,
        verified-count: u0,
        total-weight-processed: u0,
        registration-block: stacks-block-height,
        reputation: u100
      }
    )
    
    (ok true)
  )
)

(define-public (deactivate-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers { center: center }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (map-set recycling-centers { center: center }
      (merge center-data { active: false })
    )
    
    (ok true)
  )
)

(define-public (activate-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers { center: center }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (map-set recycling-centers { center: center }
      (merge center-data { active: true })
    )
    
    (ok true)
  )
)

(define-public (update-base-deposit (new-amount uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-amount u0) err-invalid-amount)
    (var-set base-deposit-amount new-amount)
    (ok true)
  )
)

(define-public (update-reward-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-multiplier u100) err-invalid-amount)
    (var-set reward-multiplier new-multiplier)
    (ok true)
  )
)

(define-public (update-quality-bonus (new-bonus uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-bonus u50) err-invalid-amount)
    (var-set quality-bonus new-bonus)
    (ok true)
  )
)

(define-public (set-waste-type-rate (waste-type uint) (rate-multiplier uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (and (>= waste-type waste-type-pet) (<= waste-type waste-type-other)) err-invalid-waste-type)
    (asserts! (> rate-multiplier u0) err-invalid-amount)
    
    (map-set waste-type-rates { waste-type: waste-type }
      { rate-multiplier: rate-multiplier }
    )
    
    (ok true)
  )
)

(define-public (pause-system)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set system-paused true)
    (ok true)
  )
)

(define-public (unpause-system)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set system-paused false)
    (ok true)
  )
)

(define-public (mark-deposit-expired (waste-id (string-ascii 64)))
  (let
    (
      (deposit-data (unwrap! (map-get? waste-deposits { waste-id: waste-id }) err-not-found))
    )
    (asserts! (>= stacks-block-height (get expiry-block deposit-data)) err-invalid-status)
    (asserts! (is-eq (get status deposit-data) status-active) err-invalid-status)
    
    (map-set waste-deposits { waste-id: waste-id }
      (merge deposit-data { status: status-expired })
    )
    
    (ok true)
  )
)

;; Initialize default waste type rates
(map-set waste-type-rates { waste-type: waste-type-pet } { rate-multiplier: u100 })
(map-set waste-type-rates { waste-type: waste-type-hdpe } { rate-multiplier: u110 })
(map-set waste-type-rates { waste-type: waste-type-pvc } { rate-multiplier: u90 })
(map-set waste-type-rates { waste-type: waste-type-ldpe } { rate-multiplier: u95 })
(map-set waste-type-rates { waste-type: waste-type-pp } { rate-multiplier: u105 })
(map-set waste-type-rates { waste-type: waste-type-ps } { rate-multiplier: u85 })
(map-set waste-type-rates { waste-type: waste-type-other } { rate-multiplier: u80 })

;; title: waste-deposit-refund
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

