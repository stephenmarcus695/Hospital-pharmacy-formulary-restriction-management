;; title: formulary-restriction-manager
;; version: 1.0.0
;; summary: Implement usage criteria, review authorization requests, coordinate committee decisions, ensure appropriate use, and control costs
;; description: Medication management platform implementing usage criteria, coordinating authorization, and optimizing drug selection

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-medication-not-found (err u102))
(define-constant err-medication-exists (err u103))
(define-constant err-request-not-found (err u104))
(define-constant err-request-exists (err u105))
(define-constant err-already-reviewed (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-authorization-expired (err u108))

;; Authorization duration constants (in blocks)
(define-constant standard-auth-duration u12960) ;; ~90 days
(define-constant extended-auth-duration u52560) ;; ~365 days
(define-constant emergency-auth-duration u1040) ;; ~72 hours

;; data vars
(define-data-var medication-counter uint u0)
(define-data-var request-counter uint u0)

;; data maps
(define-map restricted-medications
  uint
  {
    name: (string-ascii 100),
    restriction-type: (string-ascii 50),
    criteria: (string-ascii 500),
    alternatives: (optional (string-ascii 200)),
    active: bool,
    added-at: uint,
    updated-at: uint
  }
)

(define-map authorization-requests
  uint
  {
    medication-id: uint,
    patient-id: (string-ascii 50),
    prescriber: principal,
    justification: (string-ascii 500),
    status: (string-ascii 20),
    submitted-at: uint,
    reviewed-at: (optional uint),
    reviewer: (optional principal),
    reviewer-notes: (optional (string-ascii 500)),
    authorization-expires: (optional uint),
    request-type: (string-ascii 20)
  }
)

(define-map patient-authorizations
  { patient-id: (string-ascii 50), medication-id: uint }
  {
    request-id: uint,
    expires-at: uint,
    authorized-by: principal
  }
)

(define-map medication-utilization
  uint
  {
    total-requests: uint,
    approved-requests: uint,
    denied-requests: uint,
    active-authorizations: uint
  }
)

(define-map authorized-reviewers principal bool)
(define-map authorized-prescribers principal bool)

;; Initialize contract owner as authorized
(map-set authorized-reviewers contract-owner true)
(map-set authorized-prescribers contract-owner true)

;; private functions
(define-private (is-reviewer (caller principal))
  (or 
    (is-eq caller contract-owner)
    (default-to false (map-get? authorized-reviewers caller))
  )
)

(define-private (is-prescriber (caller principal))
  (or 
    (is-eq caller contract-owner)
    (default-to false (map-get? authorized-prescribers caller))
  )
)

(define-private (get-or-create-utilization (medication-id uint))
  (default-to
    {
      total-requests: u0,
      approved-requests: u0,
      denied-requests: u0,
      active-authorizations: u0
    }
    (map-get? medication-utilization medication-id)
  )
)

(define-private (calculate-expiration (request-type (string-ascii 20)) (approved-at uint))
  (if (is-eq request-type "emergency")
    (+ approved-at emergency-auth-duration)
    (if (is-eq request-type "extended")
      (+ approved-at extended-auth-duration)
      (+ approved-at standard-auth-duration)
    )
  )
)

;; public functions
(define-public (add-authorized-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-reviewers reviewer true))
  )
)

(define-public (remove-authorized-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-reviewers reviewer))
  )
)

(define-public (add-authorized-prescriber (prescriber principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-prescribers prescriber true))
  )
)

(define-public (remove-authorized-prescriber (prescriber principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-prescribers prescriber))
  )
)

(define-public (add-restricted-medication 
    (medication-id uint) 
    (name (string-ascii 100)) 
    (restriction-type (string-ascii 50)) 
    (criteria (string-ascii 500))
    (alternatives (optional (string-ascii 200))))
  (let
    ((current-time block-height))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? restricted-medications medication-id)) err-medication-exists)
    
    (map-set restricted-medications medication-id {
      name: name,
      restriction-type: restriction-type,
      criteria: criteria,
      alternatives: alternatives,
      active: true,
      added-at: current-time,
      updated-at: current-time
    })
    
    (var-set medication-counter (+ (var-get medication-counter) u1))
    (ok medication-id)
  )
)

(define-public (update-restriction-criteria 
    (medication-id uint) 
    (criteria (string-ascii 500))
    (alternatives (optional (string-ascii 200))))
  (let
    (
      (medication (unwrap! (map-get? restricted-medications medication-id) err-medication-not-found))
      (current-time block-height)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (ok (map-set restricted-medications medication-id
      (merge medication {
        criteria: criteria,
        alternatives: alternatives,
        updated-at: current-time
      })
    ))
  )
)

(define-public (deactivate-medication (medication-id uint))
  (let
    ((medication (unwrap! (map-get? restricted-medications medication-id) err-medication-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (ok (map-set restricted-medications medication-id
      (merge medication { active: false, updated-at: block-height })
    ))
  )
)

(define-public (submit-authorization-request 
    (request-id uint)
    (medication-id uint) 
    (patient-id (string-ascii 50)) 
    (justification (string-ascii 500))
    (request-type (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (current-time block-height)
      (medication (unwrap! (map-get? restricted-medications medication-id) err-medication-not-found))
      (utilization (get-or-create-utilization medication-id))
    )
    (asserts! (is-prescriber caller) err-not-authorized)
    (asserts! (is-none (map-get? authorization-requests request-id)) err-request-exists)
    (asserts! (get active medication) err-invalid-status)
    
    (map-set authorization-requests request-id {
      medication-id: medication-id,
      patient-id: patient-id,
      prescriber: caller,
      justification: justification,
      status: "pending",
      submitted-at: current-time,
      reviewed-at: none,
      reviewer: none,
      reviewer-notes: none,
      authorization-expires: none,
      request-type: request-type
    })
    
    (map-set medication-utilization medication-id
      (merge utilization { total-requests: (+ (get total-requests utilization) u1) })
    )
    
    (var-set request-counter (+ (var-get request-counter) u1))
    (ok request-id)
  )
)

(define-public (review-authorization 
    (request-id uint) 
    (approved bool) 
    (reviewer-notes (string-ascii 500)))
  (let
    (
      (request (unwrap! (map-get? authorization-requests request-id) err-request-not-found))
      (caller tx-sender)
      (current-time block-height)
      (medication-id (get medication-id request))
      (utilization (get-or-create-utilization medication-id))
    )
    (asserts! (is-reviewer caller) err-not-authorized)
    (asserts! (is-eq (get status request) "pending") err-already-reviewed)
    
    (let
      (
        (new-status (if approved "approved" "denied"))
        (expiration (if approved 
          (some (calculate-expiration (get request-type request) current-time))
          none
        ))
      )
      ;; Update request
      (map-set authorization-requests request-id
        (merge request {
          status: new-status,
          reviewed-at: (some current-time),
          reviewer: (some caller),
          reviewer-notes: (some reviewer-notes),
          authorization-expires: expiration
        })
      )
      
      ;; Update patient authorization if approved
      (if approved
        (map-set patient-authorizations 
          { patient-id: (get patient-id request), medication-id: medication-id }
          {
            request-id: request-id,
            expires-at: (unwrap-panic expiration),
            authorized-by: caller
          }
        )
        true
      )
      
      ;; Update utilization statistics
      (map-set medication-utilization medication-id
        (if approved
          (merge utilization {
            approved-requests: (+ (get approved-requests utilization) u1),
            active-authorizations: (+ (get active-authorizations utilization) u1)
          })
          (merge utilization {
            denied-requests: (+ (get denied-requests utilization) u1)
          })
        )
      )
      
      (ok approved)
    )
  )
)

(define-public (revoke-authorization (patient-id (string-ascii 50)) (medication-id uint))
  (let
    (
      (auth (unwrap! (map-get? patient-authorizations { patient-id: patient-id, medication-id: medication-id }) err-request-not-found))
      (utilization (get-or-create-utilization medication-id))
    )
    (asserts! (is-reviewer tx-sender) err-not-authorized)
    
    (map-delete patient-authorizations { patient-id: patient-id, medication-id: medication-id })
    
    (map-set medication-utilization medication-id
      (merge utilization {
        active-authorizations: (if (> (get active-authorizations utilization) u0)
          (- (get active-authorizations utilization) u1)
          u0
        )
      })
    )
    
    (ok true)
  )
)

;; read only functions
(define-read-only (get-medication-details (medication-id uint))
  (ok (map-get? restricted-medications medication-id))
)

(define-read-only (get-authorization-request (request-id uint))
  (ok (map-get? authorization-requests request-id))
)

(define-read-only (check-authorization-status (patient-id (string-ascii 50)) (medication-id uint))
  (let
    (
      (auth (map-get? patient-authorizations { patient-id: patient-id, medication-id: medication-id }))
      (current-time block-height)
    )
    (match auth
      authorization
        (ok {
          authorized: (> (get expires-at authorization) current-time),
          expires-at: (get expires-at authorization),
          request-id: (get request-id authorization)
        })
      (ok { authorized: false, expires-at: u0, request-id: u0 })
    )
  )
)

(define-read-only (get-medication-utilization (medication-id uint))
  (ok (map-get? medication-utilization medication-id))
)

(define-read-only (is-reviewer-authorized (reviewer principal))
  (ok (is-reviewer reviewer))
)

(define-read-only (is-prescriber-authorized (prescriber principal))
  (ok (is-prescriber prescriber))
)

(define-read-only (get-approval-rate (medication-id uint))
  (let
    ((utilization (get-or-create-utilization medication-id)))
    (if (> (get total-requests utilization) u0)
      (ok (/ (* (get approved-requests utilization) u100) (get total-requests utilization)))
      (ok u0)
    )
  )
)

(define-read-only (get-medication-counter)
  (ok (var-get medication-counter))
)

(define-read-only (get-request-counter)
  (ok (var-get request-counter))
)

(define-read-only (get-authorization-durations)
  (ok {
    standard: standard-auth-duration,
    extended: extended-auth-duration,
    emergency: emergency-auth-duration
  })
)

