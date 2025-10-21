(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INVALID_EMERGENCY (err u402))
(define-constant ERR_INSUFFICIENT_FUNDS (err u403))
(define-constant ERR_EMERGENCY_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_RESPONDED (err u405))
(define-constant ERR_INVALID_AMOUNT (err u406))
(define-constant ERR_EMERGENCY_CLOSED (err u407))
(define-constant ERR_NOT_VERIFIED (err u408))

(define-constant CONTRACT_OWNER tx-sender)

(define-constant EMERGENCY_ACTIVE u0)
(define-constant EMERGENCY_FUNDED u1)
(define-constant EMERGENCY_CLOSED u2)

(define-constant PRIORITY_LOW u1)
(define-constant PRIORITY_MEDIUM u2)
(define-constant PRIORITY_HIGH u3)
(define-constant PRIORITY_CRITICAL u4)

(define-data-var emergency-counter uint u0)
(define-data-var total-pool uint u0)
(define-data-var total-distributed uint u0)
(define-data-var min-donation uint u1000000)

(define-map emergencies
  { emergency-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-amount: uint,
    raised-amount: uint,
    priority: uint,
    status: uint,
    recipient: principal,
    verified: bool,
    created-at: uint,
    deadline: uint
  }
)

(define-map donations
  { donor: principal, emergency-id: uint }
  {
    amount: uint,
    timestamp: uint
  }
)

(define-map donor-stats
  { donor: principal }
  {
    total-donated: uint,
    emergency-count: uint,
    first-donation: uint,
    reputation-score: uint
  }
)

(define-map emergency-responders
  { emergency-id: uint, responder: principal }
  {
    response-amount: uint,
    response-time: uint,
    verified: bool
  }
)

(define-map fund-allocations
  { allocation-id: uint }
  {
    emergency-id: uint,
    amount: uint,
    recipient: principal,
    approved: bool,
    distributed: bool,
    approved-by: principal,
    timestamp: uint
  }
)

(define-map verified-organizations
  { organization: principal }
  {
    name: (string-ascii 100),
    verified: bool,
    verification-date: uint,
    emergency-count: uint
  }
)

(define-data-var allocation-counter uint u0)

(define-public (create-emergency
  (title (string-ascii 100))
  (description (string-ascii 500))
  (target-amount uint)
  (priority uint)
  (recipient principal)
  (deadline uint))
  (let
    (
      (emergency-id (+ (var-get emergency-counter) u1))
      (current-height burn-block-height)
    )
    (asserts! (> target-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= priority PRIORITY_CRITICAL) ERR_INVALID_EMERGENCY)
    (asserts! (> deadline current-height) ERR_INVALID_EMERGENCY)
    
    (map-set emergencies
      { emergency-id: emergency-id }
      {
        title: title,
        description: description,
        target-amount: target-amount,
        raised-amount: u0,
        priority: priority,
        status: EMERGENCY_ACTIVE,
        recipient: recipient,
        verified: false,
        created-at: current-height,
        deadline: deadline
      }
    )
    
    (var-set emergency-counter emergency-id)
    (ok emergency-id)
  )
)

(define-public (verify-emergency (emergency-id uint))
  (let
    (
      (emergency (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (not (get verified emergency)) ERR_ALREADY_RESPONDED)
    
    (map-set emergencies
      { emergency-id: emergency-id }
      (merge emergency { verified: true })
    )
    (ok true)
  )
)

(define-public (donate-to-emergency (emergency-id uint) (amount uint))
  (let
    (
      (emergency (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
      (donor-stat (default-to 
        { total-donated: u0, emergency-count: u0, first-donation: burn-block-height, reputation-score: u0 }
        (map-get? donor-stats { donor: tx-sender })
      ))
      (current-height burn-block-height)
    )
    (asserts! (is-eq (get status emergency) EMERGENCY_ACTIVE) ERR_EMERGENCY_CLOSED)
    (asserts! (get verified emergency) ERR_NOT_VERIFIED)
    (asserts! (>= amount (var-get min-donation)) ERR_INVALID_AMOUNT)
    (asserts! (< current-height (get deadline emergency)) ERR_EMERGENCY_CLOSED)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set donations
      { donor: tx-sender, emergency-id: emergency-id }
      {
        amount: (+ amount (default-to u0 (get amount (map-get? donations { donor: tx-sender, emergency-id: emergency-id })))),
        timestamp: current-height
      }
    )
    
    (map-set emergencies
      { emergency-id: emergency-id }
      (merge emergency { 
        raised-amount: (+ (get raised-amount emergency) amount),
        status: (if (>= (+ (get raised-amount emergency) amount) (get target-amount emergency)) 
                   EMERGENCY_FUNDED 
                   EMERGENCY_ACTIVE)
      })
    )
    
    (map-set donor-stats
      { donor: tx-sender }
      (merge donor-stat {
        total-donated: (+ (get total-donated donor-stat) amount),
        emergency-count: (+ (get emergency-count donor-stat) u1),
        reputation-score: (+ (get reputation-score donor-stat) (calculate-reputation-bonus amount))
      })
    )
    
    (var-set total-pool (+ (var-get total-pool) amount))
    (ok true)
  )
)

(define-public (emergency-response (emergency-id uint) (response-amount uint))
  (let
    (
      (emergency (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
      (current-height burn-block-height)
    )
    (asserts! (is-eq (get status emergency) EMERGENCY_ACTIVE) ERR_EMERGENCY_CLOSED)
    (asserts! (> response-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (< current-height (get deadline emergency)) ERR_EMERGENCY_CLOSED)
    
    (try! (stx-transfer? response-amount tx-sender (as-contract tx-sender)))
    
    (map-set emergency-responders
      { emergency-id: emergency-id, responder: tx-sender }
      {
        response-amount: response-amount,
        response-time: current-height,
        verified: false
      }
    )
    
    (var-set total-pool (+ (var-get total-pool) response-amount))
    (ok true)
  )
)

(define-public (allocate-funds (emergency-id uint) (amount uint))
  (let
    (
      (emergency (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
      (allocation-id (+ (var-get allocation-counter) u1))
      (available-funds (- (var-get total-pool) (var-get total-distributed)))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq (get status emergency) EMERGENCY_FUNDED) (is-eq (get status emergency) EMERGENCY_ACTIVE)) ERR_EMERGENCY_CLOSED)
    (asserts! (<= amount available-funds) ERR_INSUFFICIENT_FUNDS)
    (asserts! (get verified emergency) ERR_NOT_VERIFIED)
    
    (map-set fund-allocations
      { allocation-id: allocation-id }
      {
        emergency-id: emergency-id,
        amount: amount,
        recipient: (get recipient emergency),
        approved: true,
        distributed: false,
        approved-by: tx-sender,
        timestamp: burn-block-height
      }
    )
    
    (var-set allocation-counter allocation-id)
    (ok allocation-id)
  )
)

(define-public (distribute-funds (allocation-id uint))
  (let
    (
      (allocation (unwrap! (map-get? fund-allocations { allocation-id: allocation-id }) ERR_EMERGENCY_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (get approved allocation) ERR_NOT_VERIFIED)
    (asserts! (not (get distributed allocation)) ERR_ALREADY_RESPONDED)
    
    (try! (as-contract (stx-transfer? (get amount allocation) tx-sender (get recipient allocation))))
    
    (map-set fund-allocations
      { allocation-id: allocation-id }
      (merge allocation { distributed: true })
    )
    
    (var-set total-distributed (+ (var-get total-distributed) (get amount allocation)))
    (ok true)
  )
)

(define-public (close-emergency (emergency-id uint))
  (let
    (
      (emergency (unwrap! (map-get? emergencies { emergency-id: emergency-id }) ERR_EMERGENCY_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq (get status emergency) EMERGENCY_CLOSED)) ERR_EMERGENCY_CLOSED)
    
    (map-set emergencies
      { emergency-id: emergency-id }
      (merge emergency { status: EMERGENCY_CLOSED })
    )
    (ok true)
  )
)

(define-public (register-organization 
  (organization principal)
  (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set verified-organizations
      { organization: organization }
      {
        name: name,
        verified: true,
        verification-date: burn-block-height,
        emergency-count: u0
      }
    )
    (ok true)
  )
)

(define-public (update-min-donation (new-min uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-min u0) ERR_INVALID_AMOUNT)
    
    (var-set min-donation new-min)
    (ok true)
  )
)

(define-public (emergency-withdraw (amount uint))
  (let
    (
      (available-funds (- (var-get total-pool) (var-get total-distributed)))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= amount available-funds) ERR_INSUFFICIENT_FUNDS)
    
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
    (var-set total-distributed (+ (var-get total-distributed) amount))
    (ok true)
  )
)

(define-private (calculate-reputation-bonus (amount uint))
  (if (>= amount u10000000)
    u10
    (if (>= amount u5000000)
      u5
      (if (>= amount u1000000)
        u2
        u1))))

(define-read-only (get-emergency (emergency-id uint))
  (map-get? emergencies { emergency-id: emergency-id })
)

(define-read-only (get-donation (donor principal) (emergency-id uint))
  (map-get? donations { donor: donor, emergency-id: emergency-id })
)

(define-read-only (get-donor-stats (donor principal))
  (map-get? donor-stats { donor: donor })
)

(define-read-only (get-emergency-responder (emergency-id uint) (responder principal))
  (map-get? emergency-responders { emergency-id: emergency-id, responder: responder })
)

(define-read-only (get-fund-allocation (allocation-id uint))
  (map-get? fund-allocations { allocation-id: allocation-id })
)

(define-read-only (get-verified-organization (organization principal))
  (map-get? verified-organizations { organization: organization })
)

(define-read-only (get-emergency-count)
  (var-get emergency-counter)
)

(define-read-only (get-total-pool)
  (var-get total-pool)
)

(define-read-only (get-total-distributed)
  (var-get total-distributed)
)

(define-read-only (get-available-funds)
  (- (var-get total-pool) (var-get total-distributed))
)

(define-read-only (get-min-donation)
  (var-get min-donation)
)

(define-read-only (is-emergency-expired (emergency-id uint))
  (match (map-get? emergencies { emergency-id: emergency-id })
    emergency (> burn-block-height (get deadline emergency))
    false
  )
)

(define-read-only (get-emergency-progress (emergency-id uint))
  (match (map-get? emergencies { emergency-id: emergency-id })
    emergency (some (/ (* (get raised-amount emergency) u100) (get target-amount emergency)))
    (some u0)
  )
)

