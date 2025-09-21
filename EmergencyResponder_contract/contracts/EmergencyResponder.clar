;; title: EmergencyResponder
;; version: 1.0.0
;; summary: Address reputation system for protocol emergency response team effectiveness scoring
;; description: This contract tracks and manages reputation scores for emergency responders
;;              based on their effectiveness in handling protocol emergencies.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-RESPONDER-NOT-FOUND (err u101))
(define-constant ERR-RESPONDER-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-EMERGENCY-NOT-FOUND (err u104))
(define-constant ERR-EMERGENCY-ALREADY-RESOLVED (err u105))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u106))
(define-constant ERR-INVALID-TIER (err u107))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-REPUTATION-SCORE u0)
(define-constant MAX-REPUTATION-SCORE u1000)
(define-constant EMERGENCY-RESPONSE-REWARD u50)
(define-constant LATE-RESPONSE-PENALTY u10)
(define-constant FALSE-ALARM-PENALTY u25)

;; Reputation tiers
(define-constant TIER-BRONZE u0)
(define-constant TIER-SILVER u250)
(define-constant TIER-GOLD u500)
(define-constant TIER-PLATINUM u750)

;; Data variables
(define-data-var next-emergency-id uint u1)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Data maps
;; Responder information and reputation tracking
(define-map responders
  principal
  {
    reputation-score: uint,
    total-responses: uint,
    successful-responses: uint,
    registration-block: uint,
    is-active: bool,
    tier: uint
  }
)

;; Emergency incident tracking
(define-map emergencies
  uint
  {
    reporter: principal,
    description: (string-ascii 256),
    severity: uint, ;; 1-5 scale
    reported-block: uint,
    resolved-block: (optional uint),
    responder: (optional principal),
    response-time: (optional uint),
    is-false-alarm: bool,
    is-resolved: bool
  }
)

;; Response history for audit trail
(define-map response-history
  {emergency-id: uint, responder: principal}
  {
    response-block: uint,
    response-time: uint,
    outcome: uint ;; 1=successful, 2=failed, 3=false-alarm
  }
)

;; Admin list for multi-sig governance
(define-map authorized-admins principal bool)

;; Public functions

;; Register as an emergency responder
(define-public (register-responder)
  (let ((responder tx-sender))
    (if (is-some (map-get? responders responder))
      ERR-RESPONDER-ALREADY-EXISTS
      (begin
        (map-set responders responder {
          reputation-score: u100, ;; Starting reputation
          total-responses: u0,
          successful-responses: u0,
          registration-block: block-height,
          is-active: true,
          tier: TIER-BRONZE
        })
        (ok true)
      )
    )
  )
)

;; Report an emergency incident
(define-public (report-emergency (description (string-ascii 256)) (severity uint))
  (if (and (>= severity u1) (<= severity u5))
    (let ((emergency-id (var-get next-emergency-id)))
      (map-set emergencies emergency-id {
        reporter: tx-sender,
        description: description,
        severity: severity,
        reported-block: block-height,
        resolved-block: none,
        responder: none,
        response-time: none,
        is-false-alarm: false,
        is-resolved: false
      })
      (var-set next-emergency-id (+ emergency-id u1))
      (ok emergency-id)
    )
    ERR-INVALID-SCORE
  )
)

;; Respond to an emergency
(define-public (respond-to-emergency (emergency-id uint))
  (let (
    (responder tx-sender)
    (emergency-data (map-get? emergencies emergency-id))
    (responder-data (map-get? responders responder))
  )
    (match emergency-data
      emergency-info
      (match responder-data
        responder-info
        (if (and
          (get is-active responder-info)
          (not (get is-resolved emergency-info))
        )
          (let (
            (response-time (- block-height (get reported-block emergency-info)))
          )
            ;; Update emergency with responder info
            (map-set emergencies emergency-id
              (merge emergency-info {
                responder: (some responder),
                response-time: (some response-time)
              })
            )
            ;; Record response history
            (map-set response-history
              {emergency-id: emergency-id, responder: responder}
              {
                response-block: block-height,
                response-time: response-time,
                outcome: u1 ;; Assume successful initially
              }
            )
            (ok true)
          )
          ERR-EMERGENCY-ALREADY-RESOLVED
        )
        ERR-RESPONDER-NOT-FOUND
      )
      ERR-EMERGENCY-NOT-FOUND
    )
  )
)

;; Resolve an emergency and update responder reputation
(define-public (resolve-emergency (emergency-id uint) (successful bool) (false-alarm bool))
  (if (is-eq tx-sender (var-get contract-admin))
    (let (
      (emergency-data (map-get? emergencies emergency-id))
    )
      (match emergency-data
        emergency-info
        (if (not (get is-resolved emergency-info))
          (match (get responder emergency-info)
            responder-principal
            (let (
              (responder-data (unwrap! (map-get? responders responder-principal) ERR-RESPONDER-NOT-FOUND))
              (response-time (unwrap! (get response-time emergency-info) ERR-EMERGENCY-NOT-FOUND))
              (new-reputation (calculate-new-reputation
                (get reputation-score responder-data)
                successful
                false-alarm
                response-time
                (get severity emergency-info)
              ))
              (new-total-responses (+ (get total-responses responder-data) u1))
              (new-successful-responses
                (if successful
                  (+ (get successful-responses responder-data) u1)
                  (get successful-responses responder-data)
                )
              )
              (new-tier (calculate-tier new-reputation))
            )
              ;; Update emergency status
              (map-set emergencies emergency-id
                (merge emergency-info {
                  resolved-block: (some block-height),
                  is-false-alarm: false-alarm,
                  is-resolved: true
                })
              )
              ;; Update responder reputation
              (map-set responders responder-principal
                (merge responder-data {
                  reputation-score: new-reputation,
                  total-responses: new-total-responses,
                  successful-responses: new-successful-responses,
                  tier: new-tier
                })
              )
              ;; Update response history
              (map-set response-history
                {emergency-id: emergency-id, responder: responder-principal}
                {
                  response-block: block-height,
                  response-time: response-time,
                  outcome: (if false-alarm u3 (if successful u1 u2))
                }
              )
              (ok true)
            )
            (ok true) ;; No responder assigned, just mark as resolved
          )
          ERR-EMERGENCY-ALREADY-RESOLVED
        )
        ERR-EMERGENCY-NOT-FOUND
      )
    )
    ERR-NOT-AUTHORIZED
  )
)

;; Admin function to update responder status
(define-public (set-responder-status (responder principal) (active bool))
  (if (is-eq tx-sender (var-get contract-admin))
    (match (map-get? responders responder)
      responder-data
      (begin
        (map-set responders responder
          (merge responder-data {is-active: active})
        )
        (ok true)
      )
      ERR-RESPONDER-NOT-FOUND
    )
    ERR-NOT-AUTHORIZED
  )
)

;; Admin function to transfer contract ownership
(define-public (transfer-admin (new-admin principal))
  (if (is-eq tx-sender (var-get contract-admin))
    (begin
      (var-set contract-admin new-admin)
      (ok true)
    )
    ERR-NOT-AUTHORIZED
  )
)

;; Read-only functions

;; Get responder information
(define-read-only (get-responder (responder principal))
  (map-get? responders responder)
)

;; Get emergency information
(define-read-only (get-emergency (emergency-id uint))
  (map-get? emergencies emergency-id)
)

;; Get response history
(define-read-only (get-response-history (emergency-id uint) (responder principal))
  (map-get? response-history {emergency-id: emergency-id, responder: responder})
)

;; Get responder tier name
(define-read-only (get-tier-name (reputation uint))
  (if (>= reputation TIER-PLATINUM) "Platinum"
    (if (>= reputation TIER-GOLD) "Gold"
      (if (>= reputation TIER-SILVER) "Silver"
        "Bronze"
      )
    )
  )
)

;; Check if responder meets minimum reputation for tier
(define-read-only (meets-tier-requirement (responder principal) (required-tier uint))
  (match (map-get? responders responder)
    responder-data
    (>= (get reputation-score responder-data) required-tier)
    false
  )
)

;; Get contract admin
(define-read-only (get-admin)
  (var-get contract-admin)
)

;; Get total active responders
(define-read-only (get-next-emergency-id)
  (var-get next-emergency-id)
)

;; Private functions

;; Calculate new reputation score based on performance
(define-private (calculate-new-reputation (current-reputation uint) (successful bool) (false-alarm bool) (response-time uint) (severity uint))
  (let (
    (base-change
      (if false-alarm
        FALSE-ALARM-PENALTY
        (if successful
          (+ EMERGENCY-RESPONSE-REWARD (* severity u10))
          (* severity u5)
        )
      )
    )
    (time-penalty (if (> response-time u10) LATE-RESPONSE-PENALTY u0))
    (total-penalty (+ base-change time-penalty))
    (new-reputation
      (if (or false-alarm (not successful))
        ;; Apply penalty, ensure we don't go below minimum
        (if (> total-penalty current-reputation)
          MIN-REPUTATION-SCORE
          (- current-reputation total-penalty)
        )
        ;; Apply reward, ensure we don't exceed maximum
        (let ((potential-new (+ current-reputation (- base-change time-penalty))))
          (if (> potential-new MAX-REPUTATION-SCORE)
            MAX-REPUTATION-SCORE
            potential-new
          )
        )
      )
    )
  )
    new-reputation
  )
)

;; Calculate tier based on reputation score
(define-private (calculate-tier (reputation uint))
  (if (>= reputation TIER-PLATINUM) TIER-PLATINUM
    (if (>= reputation TIER-GOLD) TIER-GOLD
      (if (>= reputation TIER-SILVER) TIER-SILVER
        TIER-BRONZE
      )
    )
  )
)