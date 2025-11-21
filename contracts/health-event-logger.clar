;; Health Event Logger Smart Contract
;; Logs veterinary activities and health updates immutably on-chain

;; ---------------------------------------------
;; Error codes and constants
;; ---------------------------------------------
(define-constant err-unauthorized (err u200))
(define-constant err-animal-not-found (err u201))
(define-constant err-event-not-found (err u202))
(define-constant err-invalid-data (err u203))
(define-constant err-owner-only (err u204))
(define-constant err-logger-inactive (err u205))

(define-constant contract-owner tx-sender)

;; Event type constants
(define-constant event-vaccination "vaccination")
(define-constant event-treatment "treatment")
(define-constant event-checkup "checkup")
(define-constant event-diagnosis "diagnosis")
(define-constant event-surgery "surgery")

;; ---------------------------------------------
;; Data variables
;; ---------------------------------------------
(define-data-var event-counter uint u0)
(define-data-var logger-active bool true)

;; ---------------------------------------------
;; Data maps
;; ---------------------------------------------
(define-map health-events
  { event-id: uint }
  {
    animal-id: uint,
    event-type: (string-ascii 20),
    description: (string-ascii 500),
    veterinarian: principal,
    event-date: uint,
    logged-at: uint,
    severity: (optional (string-ascii 20)),
    follow-up-required: bool,
    cost: (optional uint)
  }
)

(define-map animal-events
  { animal-id: uint }
  { event-ids: (list 1000 uint) }
)

(define-map vaccinations
  { event-id: uint }
  {
    vaccine-name: (string-ascii 100),
    batch-number: (optional (string-ascii 50)),
    expiry-date: (optional uint),
    dosage: (optional (string-ascii 50)),
    next-due-date: (optional uint)
  }
)

(define-map treatments
  { event-id: uint }
  {
    medication: (string-ascii 100),
    dosage: (string-ascii 50),
    duration-days: uint,
    administration-method: (string-ascii 50),
    prescription-id: (optional (string-ascii 100))
  }
)

(define-map diagnoses
  { event-id: uint }
  {
    condition: (string-ascii 100),
    symptoms: (string-ascii 500),
    test-results: (optional (string-ascii 500)),
    prognosis: (optional (string-ascii 500)),
    treatment-plan: (optional (string-ascii 500))
  }
)

(define-map veterinarian-stats
  { vet: principal }
  {
    total-events: uint,
    last-event-date: uint,
    specialization: (optional (string-ascii 100))
  }
)

;; ---------------------------------------------
;; Read-only functions
;; ---------------------------------------------
(define-read-only (get-health-event (event-id uint))
  (ok (map-get? health-events { event-id: event-id }))
)

(define-read-only (get-vaccination-details (event-id uint))
  (ok (map-get? vaccinations { event-id: event-id }))
)

(define-read-only (get-treatment-details (event-id uint))
  (ok (map-get? treatments { event-id: event-id }))
)

(define-read-only (get-diagnosis-details (event-id uint))
  (ok (map-get? diagnoses { event-id: event-id }))
)

(define-read-only (get-animal-events (animal-id uint))
  (ok (default-to { event-ids: (list) }
      (map-get? animal-events { animal-id: animal-id })))
)

(define-read-only (get-event-count)
  (ok (var-get event-counter))
)

(define-read-only (get-veterinarian-stats (vet principal))
  (ok (map-get? veterinarian-stats { vet: vet }))
)

(define-read-only (is-logger-active)
  (ok (var-get logger-active))
)

;; ---------------------------------------------
;; Private helpers
;; ---------------------------------------------
(define-private (add-event-to-animal (animal-id uint) (event-id uint))
  (let
    (
      (current-events (default-to { event-ids: (list) }
                       (map-get? animal-events { animal-id: animal-id })))
      (updated-list (unwrap-panic (as-max-len?
                      (append (get event-ids current-events) event-id)
                      u1000)))
    )
    (map-set animal-events
      { animal-id: animal-id }
      { event-ids: updated-list }
    )
  )
)

(define-private (update-vet-stats (vet principal))
  (let
    (
      (current-stats (map-get? veterinarian-stats { vet: vet }))
    )
    (match current-stats
      stats
        (map-set veterinarian-stats
          { vet: vet }
          {
            total-events: (+ (get total-events stats) u1),
            last-event-date: burn-block-height,
            specialization: (get specialization stats)
          }
        )
      (map-set veterinarian-stats
        { vet: vet }
        {
          total-events: u1,
          last-event-date: burn-block-height,
          specialization: none
        }
      )
    )
  )
)

;; ---------------------------------------------
;; Public functions - Core event logging
;; ---------------------------------------------
(define-public (log-health-event
  (animal-id uint)
  (event-type (string-ascii 20))
  (description (string-ascii 500))
  (event-date uint)
  (severity (optional (string-ascii 20)))
  (follow-up-required bool)
  (cost (optional uint))
)
  (let
    (
      (new-event-id (+ (var-get event-counter) u1))
      (caller tx-sender)
    )
    (asserts! (var-get logger-active) err-logger-inactive)
    (asserts! (> (len event-type) u0) err-invalid-data)
    (asserts! (> (len description) u0) err-invalid-data)

    (map-set health-events
      { event-id: new-event-id }
      {
        animal-id: animal-id,
        event-type: event-type,
        description: description,
        veterinarian: caller,
        event-date: event-date,
        logged-at: burn-block-height,
        severity: severity,
        follow-up-required: follow-up-required,
        cost: cost
      }
    )

    (add-event-to-animal animal-id new-event-id)
    (update-vet-stats caller)
    (var-set event-counter new-event-id)
    (ok new-event-id)
  )
)

;; ---------------------------------------------
;; Vaccination logging
;; ---------------------------------------------
(define-public (log-vaccination
  (animal-id uint)
  (description (string-ascii 500))
  (vaccine-name (string-ascii 100))
  (batch-number (optional (string-ascii 50)))
  (expiry-date (optional uint))
  (dosage (optional (string-ascii 50)))
  (next-due-date (optional uint))
  (cost (optional uint))
)
  (let
    (
      (event-result (try! (log-health-event
                            animal-id
                            event-vaccination
                            description
                            burn-block-height
                            none
                            (is-some next-due-date)
                            cost)))
    )
    (map-set vaccinations
      { event-id: event-result }
      {
        vaccine-name: vaccine-name,
        batch-number: batch-number,
        expiry-date: expiry-date,
        dosage: dosage,
        next-due-date: next-due-date
      }
    )
    (ok event-result)
  )
)

;; ---------------------------------------------
;; Treatment logging
;; ---------------------------------------------
(define-public (log-treatment
  (animal-id uint)
  (description (string-ascii 500))
  (medication (string-ascii 100))
  (dosage (string-ascii 50))
  (duration-days uint)
  (administration-method (string-ascii 50))
  (prescription-id (optional (string-ascii 100)))
  (severity (optional (string-ascii 20)))
  (cost (optional uint))
)
  (let
    (
      (event-result (try! (log-health-event
                            animal-id
                            event-treatment
                            description
                            burn-block-height
                            severity
                            (> duration-days u0)
                            cost)))
    )
    (map-set treatments
      { event-id: event-result }
      {
        medication: medication,
        dosage: dosage,
        duration-days: duration-days,
        administration-method: administration-method,
        prescription-id: prescription-id
      }
    )
    (ok event-result)
  )
)

;; ---------------------------------------------
;; Diagnosis logging
;; ---------------------------------------------
(define-public (log-diagnosis
  (animal-id uint)
  (description (string-ascii 500))
  (condition (string-ascii 100))
  (symptoms (string-ascii 500))
  (test-results (optional (string-ascii 500)))
  (prognosis (optional (string-ascii 500)))
  (treatment-plan (optional (string-ascii 500)))
  (severity (optional (string-ascii 20)))
  (cost (optional uint))
)
  (let
    (
      (event-result (try! (log-health-event
                            animal-id
                            event-diagnosis
                            description
                            burn-block-height
                            severity
                            (is-some treatment-plan)
                            cost)))
    )
    (map-set diagnoses
      { event-id: event-result }
      {
        condition: condition,
        symptoms: symptoms,
        test-results: test-results,
        prognosis: prognosis,
        treatment-plan: treatment-plan
      }
    )
    (ok event-result)
  )
)

;; ---------------------------------------------
;; Checkup logging
;; ---------------------------------------------
(define-public (log-checkup
  (animal-id uint)
  (description (string-ascii 500))
  (findings (string-ascii 500))
  (follow-up-required bool)
  (cost (optional uint))
)
  (log-health-event
    animal-id
    event-checkup
    description
    burn-block-height
    none
    follow-up-required
    cost
  )
)

;; ---------------------------------------------
;; Veterinarian management
;; ---------------------------------------------
(define-public (update-vet-specialization (specialization (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (current-stats (map-get? veterinarian-stats { vet: caller }))
    )
    (match current-stats
      stats
        (ok (map-set veterinarian-stats
          { vet: caller }
          (merge stats { specialization: (some specialization) })
        ))
      (ok (map-set veterinarian-stats
        { vet: caller }
        {
          total-events: u0,
          last-event-date: u0,
          specialization: (some specialization)
        }
      ))
    )
  )
)

;; ---------------------------------------------
;; Admin functions
;; ---------------------------------------------
(define-public (toggle-logger-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set logger-active (not (var-get logger-active))))
  )
)

(define-public (batch-log-events
  (events-data (list 20 {
    animal-id: uint,
    event-type: (string-ascii 20),
    description: (string-ascii 500),
    event-date: uint,
    severity: (optional (string-ascii 20)),
    follow-up-required: bool,
    cost: (optional uint)
  }))
)
  (begin
    (asserts! (var-get logger-active) err-logger-inactive)
    (ok (map log-single-event events-data))
  )
)

(define-private (log-single-event
  (event-data {
    animal-id: uint,
    event-type: (string-ascii 20),
    description: (string-ascii 500),
    event-date: uint,
    severity: (optional (string-ascii 20)),
    follow-up-required: bool,
    cost: (optional uint)
  })
)
  (log-health-event
    (get animal-id event-data)
    (get event-type event-data)
    (get description event-data)
    (get event-date event-data)
    (get severity event-data)
    (get follow-up-required event-data)
    (get cost event-data)
  )
)
