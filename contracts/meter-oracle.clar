;; Meter Oracle Contract
;; Smart meter attestations for actual usage
;; Provides tamper-resistant consumption records

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-unauthorized (err u301))
(define-constant err-invalid-reading (err u302))
(define-constant err-meter-not-found (err u303))
(define-constant err-already-registered (err u304))
(define-constant err-reading-too-old (err u305))
(define-constant err-invalid-timestamp (err u306))
(define-constant err-quota-exceeded (err u307))
(define-constant err-meter-inactive (err u308))

(define-constant max-reading-age u144) ;; approximately 1 day in blocks

;; Data Variables
(define-data-var total-meters-registered uint u0)
(define-data-var total-readings-submitted uint u0)
(define-data-var total-consumption uint u0)

;; Data Maps
(define-map authorized-meters principal bool)
(define-map meter-info principal {
  owner: principal,
  location: (string-ascii 100),
  registered-at: uint,
  active: bool,
  total-consumption: uint
})

(define-map meter-readings { meter: principal, timestamp: uint } {
  consumption: uint,
  block-height: uint,
  verified: bool
})

(define-map user-quotas principal { allocated: uint, consumed: uint, remaining: uint })
(define-map daily-consumption { meter: principal, day: uint } uint)
(define-map reading-history uint { meter: principal, consumption: uint, timestamp: uint, block: uint })
(define-map meter-statistics principal { total-readings: uint, average-consumption: uint, last-reading: uint })

;; Read-only functions

(define-read-only (is-authorized-meter (meter principal))
  (default-to false (map-get? authorized-meters meter))
)

(define-read-only (get-meter-info (meter principal))
  (map-get? meter-info meter)
)

(define-read-only (get-meter-reading (meter principal) (timestamp uint))
  (map-get? meter-readings { meter: meter, timestamp: timestamp })
)

(define-read-only (get-user-quota (user principal))
  (default-to 
    { allocated: u0, consumed: u0, remaining: u0 }
    (map-get? user-quotas user)
  )
)

(define-read-only (get-daily-consumption (meter principal) (day uint))
  (default-to u0 (map-get? daily-consumption { meter: meter, day: day }))
)

(define-read-only (get-meter-statistics (meter principal))
  (default-to
    { total-readings: u0, average-consumption: u0, last-reading: u0 }
    (map-get? meter-statistics meter)
  )
)

(define-read-only (get-total-meters)
  (var-get total-meters-registered)
)

(define-read-only (get-total-readings)
  (var-get total-readings-submitted)
)

(define-read-only (get-total-consumption)
  (var-get total-consumption)
)

(define-read-only (verify-reading-timestamp (timestamp uint) (current-block uint))
  (let
    (
      (block-diff (- current-block timestamp))
    )
    (and 
      (<= timestamp current-block)
      (<= block-diff max-reading-age)
    )
  )
)

(define-read-only (calculate-remaining-quota (user principal))
  (let
    (
      (quota (get-user-quota user))
      (allocated (get allocated quota))
      (consumed (get consumed quota))
    )
    (if (>= consumed allocated)
      u0
      (- allocated consumed)
    )
  )
)

(define-read-only (get-consumption-rate (meter principal) (days uint))
  (let
    (
      (stats (get-meter-statistics meter))
      (total-readings (get total-readings stats))
      (avg-consumption (get average-consumption stats))
    )
    (if (> total-readings u0)
      (ok (/ (* avg-consumption days) total-readings))
      (ok u0)
    )
  )
)

;; Private functions

(define-private (update-meter-statistics (meter principal) (consumption uint))
  (let
    (
      (current-stats (get-meter-statistics meter))
      (total-readings (get total-readings current-stats))
      (old-avg (get average-consumption current-stats))
      (new-readings (+ total-readings u1))
      (new-avg (/ (+ (* old-avg total-readings) consumption) new-readings))
    )
    (map-set meter-statistics meter
      {
        total-readings: new-readings,
        average-consumption: new-avg,
        last-reading: stacks-block-height
      }
    )
    true
  )
)

(define-private (update-daily-consumption (meter principal) (consumption uint))
  (let
    (
      (current-day (/ stacks-block-height u144)) ;; approximate day
      (current-consumption (get-daily-consumption meter current-day))
    )
    (map-set daily-consumption
      { meter: meter, day: current-day }
      (+ current-consumption consumption)
    )
    true
  )
)

;; Public functions

(define-public (register-meter (meter principal) (owner principal) (location (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (get-meter-info meter)) err-already-registered)
    
    (map-set meter-info meter
      {
        owner: owner,
        location: location,
        registered-at: stacks-block-height,
        active: true,
        total-consumption: u0
      }
    )
    
    (map-set authorized-meters meter true)
    (var-set total-meters-registered (+ (var-get total-meters-registered) u1))
    
    (ok true)
  )
)

(define-public (submit-reading (consumption uint) (timestamp uint))
  (let
    (
      (meter tx-sender)
      (meter-data (unwrap! (get-meter-info meter) err-meter-not-found))
      (meter-owner (get owner meter-data))
      (user-quota (get-user-quota meter-owner))
      (new-consumed (+ (get consumed user-quota) consumption))
    )
    (asserts! (is-authorized-meter meter) err-unauthorized)
    (asserts! (get active meter-data) err-meter-inactive)
    (asserts! (> consumption u0) err-invalid-reading)
    (asserts! (verify-reading-timestamp timestamp stacks-block-height) err-reading-too-old)
    (asserts! (<= new-consumed (get allocated user-quota)) err-quota-exceeded)
    
    (map-set meter-readings
      { meter: meter, timestamp: timestamp }
      {
        consumption: consumption,
        block-height: stacks-block-height,
        verified: true
      }
    )
    
    (map-set user-quotas meter-owner
      {
        allocated: (get allocated user-quota),
        consumed: new-consumed,
        remaining: (- (get allocated user-quota) new-consumed)
      }
    )
    
    (map-set meter-info meter
      (merge meter-data 
        { total-consumption: (+ (get total-consumption meter-data) consumption) }
      )
    )
    
    (update-meter-statistics meter consumption)
    (update-daily-consumption meter consumption)
    
    (map-set reading-history (var-get total-readings-submitted)
      {
        meter: meter,
        consumption: consumption,
        timestamp: timestamp,
        block: stacks-block-height
      }
    )
    
    (var-set total-readings-submitted (+ (var-get total-readings-submitted) u1))
    (var-set total-consumption (+ (var-get total-consumption) consumption))
    
    (ok true)
  )
)

(define-public (allocate-quota (user principal) (amount uint))
  (let
    (
      (current-quota (get-user-quota user))
      (current-allocated (get allocated current-quota))
      (current-consumed (get consumed current-quota))
      (new-allocated (+ current-allocated amount))
      (new-remaining (- new-allocated current-consumed))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-reading)
    
    (map-set user-quotas user
      {
        allocated: new-allocated,
        consumed: current-consumed,
        remaining: new-remaining
      }
    )
    
    (ok new-allocated)
  )
)

(define-public (revoke-meter (meter principal))
  (let
    (
      (meter-data (unwrap! (get-meter-info meter) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-meters meter false)
    (map-set meter-info meter
      (merge meter-data { active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-meter (meter principal))
  (let
    (
      (meter-data (unwrap! (get-meter-info meter) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-meters meter true)
    (map-set meter-info meter
      (merge meter-data { active: true })
    )
    
    (ok true)
  )
)

(define-public (verify-reading (meter principal) (timestamp uint) (verified bool))
  (let
    (
      (reading (unwrap! (get-meter-reading meter timestamp) err-invalid-reading))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set meter-readings
      { meter: meter, timestamp: timestamp }
      (merge reading { verified: verified })
    )
    
    (ok true)
  )
)

(define-public (update-meter-location (meter principal) (new-location (string-ascii 100)))
  (let
    (
      (meter-data (unwrap! (get-meter-info meter) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set meter-info meter
      (merge meter-data { location: new-location })
    )
    
    (ok true)
  )
)

(define-public (reset-quota (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set user-quotas user
      { allocated: u0, consumed: u0, remaining: u0 }
    )
    
    (ok true)
  )
)

(define-public (transfer-meter-ownership (meter principal) (new-owner principal))
  (let
    (
      (meter-data (unwrap! (get-meter-info meter) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set meter-info meter
      (merge meter-data { owner: new-owner })
    )
    
    (ok true)
  )
)

;; title: meter-oracle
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

