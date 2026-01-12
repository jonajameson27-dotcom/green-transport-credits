;; Green Transport Credits Smart Contract
;; A tokenized reward system for emission-free transportation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-mode (err u103))
(define-constant err-invalid-distance (err u104))
(define-constant err-session-not-active (err u105))
(define-constant err-session-already-completed (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-session-too-old (err u110))
(define-constant err-already-verified (err u111))

;; Transport modes
(define-constant mode-walking u1)
(define-constant mode-biking u2)
(define-constant mode-electric u3)

;; Credit rates per kilometer (multiplied by 100 for precision)
(define-constant credits-per-km-walking u1000)
(define-constant credits-per-km-biking u1500)
(define-constant credits-per-km-electric u2000)

;; Bonus multipliers (multiplied by 100)
(define-constant streak-bonus-7day u110)
(define-constant streak-bonus-30day u125)
(define-constant streak-bonus-90day u150)
(define-constant verified-route-bonus u120)

;; Time constants
(define-constant one-day-blocks u144)
(define-constant seven-days-blocks u1008)
(define-constant thirty-days-blocks u4320)
(define-constant ninety-days-blocks u12960)
(define-constant max-session-duration u288)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var session-counter uint u0)
(define-data-var total-credits-issued uint u0)
(define-data-var total-journeys-completed uint u0)
(define-data-var min-distance-meters uint u100)
(define-data-var max-distance-meters uint u100000)

;; Data Maps
(define-map user-profiles
  principal
  {
    total-credits: uint,
    total-journeys: uint,
    current-streak: uint,
    last-activity-block: uint,
    total-distance-km: uint,
    walking-trips: uint,
    biking-trips: uint,
    electric-trips: uint,
    verified-trips: uint,
    registered-block: uint
  }
)

(define-map credit-balances
  principal
  uint
)

(define-map journey-sessions
  uint
  {
    user: principal,
    transport-mode: uint,
    start-block: uint,
    end-block: uint,
    distance-meters: uint,
    credits-earned: uint,
    is-completed: bool,
    is-verified: bool,
    verification-block: uint
  }
)

(define-map user-session-index
  principal
  (list 100 uint)
)

(define-map daily-leaderboard
  uint
  (list 10 {user: principal, credits: uint})
)

(define-map verified-routes
  {start-hash: (buff 32), end-hash: (buff 32)}
  {verified: bool, count: uint}
)

;; Private Functions

(define-private (calculate-base-credits (mode uint) (distance-meters uint))
  (let
    (
      (distance-km (/ distance-meters u1000))
      (rate (if (is-eq mode mode-walking)
              credits-per-km-walking
              (if (is-eq mode mode-biking)
                credits-per-km-biking
                credits-per-km-electric)))
    )
    (/ (* distance-km rate) u100)
  )
)

(define-private (calculate-streak-bonus (streak uint))
  (if (>= streak ninety-days-blocks)
    streak-bonus-90day
    (if (>= streak thirty-days-blocks)
      streak-bonus-30day
      (if (>= streak seven-days-blocks)
        streak-bonus-7day
        u100)))
)

(define-private (apply-bonuses (base-credits uint) (streak-multiplier uint) (is-verified bool))
  (let
    (
      (with-streak (/ (* base-credits streak-multiplier) u100))
      (final-credits (if is-verified
                       (/ (* with-streak verified-route-bonus) u100)
                       with-streak))
    )
    final-credits
  )
)

(define-private (update-streak (user principal) (current-block uint))
  (let
    (
      (profile (default-to
                {
                  total-credits: u0,
                  total-journeys: u0,
                  current-streak: u0,
                  last-activity-block: u0,
                  total-distance-km: u0,
                  walking-trips: u0,
                  biking-trips: u0,
                  electric-trips: u0,
                  verified-trips: u0,
                  registered-block: current-block
                }
                (map-get? user-profiles user)))
      (last-block (get last-activity-block profile))
      (block-diff (- current-block last-block))
      (new-streak (if (<= block-diff one-day-blocks)
                    (+ (get current-streak profile) u1)
                    u0))
    )
    new-streak
  )
)

(define-private (is-valid-mode (mode uint))
  (or (is-eq mode mode-walking)
      (or (is-eq mode mode-biking)
          (is-eq mode mode-electric)))
)

(define-private (get-or-create-profile (user principal))
  (default-to
    {
      total-credits: u0,
      total-journeys: u0,
      current-streak: u0,
      last-activity-block: u0,
      total-distance-km: u0,
      walking-trips: u0,
      biking-trips: u0,
      electric-trips: u0,
      verified-trips: u0,
      registered-block: u0
    }
    (map-get? user-profiles user))
)

(define-private (increment-mode-counter (profile (tuple (total-credits uint) (total-journeys uint) (current-streak uint) (last-activity-block uint) (total-distance-km uint) (walking-trips uint) (biking-trips uint) (electric-trips uint) (verified-trips uint) (registered-block uint))) (mode uint))
  (if (is-eq mode mode-walking)
    (merge profile {walking-trips: (+ (get walking-trips profile) u1)})
    (if (is-eq mode mode-biking)
      (merge profile {biking-trips: (+ (get biking-trips profile) u1)})
      (merge profile {electric-trips: (+ (get electric-trips profile) u1)})))
)

;; Read-Only Functions

(define-read-only (get-balance (user principal))
  (ok (default-to u0 (map-get? credit-balances user)))
)

(define-read-only (get-user-profile (user principal))
  (ok (get-or-create-profile user))
)

(define-read-only (get-session (session-id uint))
  (ok (map-get? journey-sessions session-id))
)

(define-read-only (get-credit-rate (mode uint))
  (ok (if (is-eq mode mode-walking)
        credits-per-km-walking
        (if (is-eq mode mode-biking)
          credits-per-km-biking
          credits-per-km-electric)))
)

(define-read-only (calculate-potential-credits (mode uint) (distance-meters uint) (user principal))
  (let
    (
      (profile (get-or-create-profile user))
      (base-credits (calculate-base-credits mode distance-meters))
      (streak-multiplier (calculate-streak-bonus (get current-streak profile)))
      (final-credits (apply-bonuses base-credits streak-multiplier false))
    )
    (ok final-credits)
  )
)

(define-read-only (get-user-sessions (user principal))
  (ok (default-to (list) (map-get? user-session-index user)))
)

(define-read-only (get-total-stats)
  (ok {
    total-credits-issued: (var-get total-credits-issued),
    total-journeys: (var-get total-journeys-completed),
    session-counter: (var-get session-counter),
    contract-paused: (var-get contract-paused)
  })
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-user-rank (user principal))
  (let
    (
      (profile (get-or-create-profile user))
    )
    (ok {
      total-credits: (get total-credits profile),
      total-journeys: (get total-journeys profile),
      streak: (get current-streak profile)
    })
  )
)

;; Public Functions

(define-public (start-journey (transport-mode uint) (estimated-distance uint))
  (let
    (
      (user tx-sender)
      (new-session-id (+ (var-get session-counter) u1))
      (profile (get-or-create-profile user))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-valid-mode transport-mode) err-invalid-mode)
    (asserts! (>= estimated-distance (var-get min-distance-meters)) err-invalid-distance)
    (asserts! (<= estimated-distance (var-get max-distance-meters)) err-invalid-distance)
    
    (map-set journey-sessions new-session-id
      {
        user: user,
        transport-mode: transport-mode,
        start-block: stacks-block-height,
        end-block: u0,
        distance-meters: estimated-distance,
        credits-earned: u0,
        is-completed: false,
        is-verified: false,
        verification-block: u0
      }
    )
    
    (var-set session-counter new-session-id)
    
    (let
      (
        (current-sessions (default-to (list) (map-get? user-session-index user)))
        (updated-sessions (unwrap-panic (as-max-len? (append current-sessions new-session-id) u100)))
      )
      (map-set user-session-index user updated-sessions)
    )
    
    (ok new-session-id)
  )
)

(define-public (complete-journey (session-id uint))
  (let
    (
      (session (unwrap! (map-get? journey-sessions session-id) err-not-found))
      (user tx-sender)
      (session-user (get user session))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq user session-user) err-unauthorized)
    (asserts! (not (get is-completed session)) err-session-already-completed)
    (asserts! (< (- stacks-block-height (get start-block session)) max-session-duration) err-session-too-old)
    
    (let
      (
        (profile (get-or-create-profile user))
        (new-streak (update-streak user stacks-block-height))
        (base-credits (calculate-base-credits (get transport-mode session) (get distance-meters session)))
        (streak-multiplier (calculate-streak-bonus new-streak))
        (final-credits (apply-bonuses base-credits streak-multiplier (get is-verified session)))
        (current-balance (default-to u0 (map-get? credit-balances user)))
        (distance-km (/ (get distance-meters session) u1000))
      )
      (map-set journey-sessions session-id
        (merge session {
          end-block: stacks-block-height,
          credits-earned: final-credits,
          is-completed: true
        })
      )
      
      (map-set credit-balances user (+ current-balance final-credits))
      
      (let
        (
          (updated-profile (increment-mode-counter profile (get transport-mode session)))
        )
        (map-set user-profiles user
          (merge updated-profile {
            total-credits: (+ (get total-credits updated-profile) final-credits),
            total-journeys: (+ (get total-journeys updated-profile) u1),
            current-streak: new-streak,
            last-activity-block: stacks-block-height,
            total-distance-km: (+ (get total-distance-km updated-profile) distance-km)
          })
        )
      )
      
      (var-set total-credits-issued (+ (var-get total-credits-issued) final-credits))
      (var-set total-journeys-completed (+ (var-get total-journeys-completed) u1))
      
      (ok final-credits)
    )
  )
)

(define-public (transfer-credits (recipient principal) (amount uint))
  (let
    (
      (sender tx-sender)
      (sender-balance (default-to u0 (map-get? credit-balances sender)))
      (recipient-balance (default-to u0 (map-get? credit-balances recipient)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    
    (map-set credit-balances sender (- sender-balance amount))
    (map-set credit-balances recipient (+ recipient-balance amount))
    
    (ok true)
  )
)

(define-public (redeem-credits (amount uint))
  (let
    (
      (user tx-sender)
      (balance (default-to u0 (map-get? credit-balances user)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= balance amount) err-insufficient-balance)
    
    (map-set credit-balances user (- balance amount))
    
    (ok true)
  )
)

(define-public (verify-journey (session-id uint))
  (let
    (
      (session (unwrap! (map-get? journey-sessions session-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-completed session) err-session-not-active)
    (asserts! (not (get is-verified session)) err-already-verified)
    
    (map-set journey-sessions session-id
      (merge session {
        is-verified: true,
        verification-block: stacks-block-height
      })
    )
    
    (let
      (
        (user (get user session))
        (profile (get-or-create-profile user))
      )
      (map-set user-profiles user
        (merge profile {
          verified-trips: (+ (get verified-trips profile) u1)
        })
      )
    )
    
    (ok true)
  )
)

(define-public (update-distance-limits (min-distance uint) (max-distance uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-distance max-distance) err-invalid-distance)
    
    (var-set min-distance-meters min-distance)
    (var-set max-distance-meters max-distance)
    
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; title: green-transport-credits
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

