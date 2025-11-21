;; Animal ID Registry Smart Contract
;; Registers and manages unique identities for livestock on the blockchain

;; ---------------------------------------------
;; Errors and constants
;; ---------------------------------------------
(define-constant err-owner-only (err u100))
(define-constant err-animal-exists (err u101))
(define-constant err-animal-not-found (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-data (err u104))

;; the deployer is the owner
(define-constant contract-owner tx-sender)

;; ---------------------------------------------
;; Data Variables
;; ---------------------------------------------
(define-data-var animal-counter uint u0)
(define-data-var registry-active bool true)

;; ---------------------------------------------
;; Data Maps
;; ---------------------------------------------
(define-map animals
  { animal-id: uint }
  {
    owner: principal,
    species: (string-ascii 50),
    breed: (string-ascii 50),
    birth-date: uint,
    registration-date: uint,
    status: (string-ascii 20),
    microchip-id: (optional (string-ascii 50)),
    origin-farm: (optional (string-ascii 100))
  }
)

(define-map owner-animals
  { owner: principal }
  { animal-ids: (list 1000 uint) }
)

(define-map animal-metadata
  { animal-id: uint }
  {
    color: (optional (string-ascii 30)),
    weight-kg: (optional uint),
    gender: (optional (string-ascii 10)),
    parent-ids: (optional (list 2 uint)),
    notes: (optional (string-ascii 500))
  }
)

;; ---------------------------------------------
;; Read-only functions
;; ---------------------------------------------
(define-read-only (get-animal (animal-id uint))
  (ok (map-get? animals { animal-id: animal-id }))
)

(define-read-only (get-animal-metadata (animal-id uint))
  (ok (map-get? animal-metadata { animal-id: animal-id }))
)

(define-read-only (get-owner-animals (owner principal))
  (ok (default-to { animal-ids: (list) }
      (map-get? owner-animals { owner: owner })))
)

(define-read-only (get-animal-count)
  (ok (var-get animal-counter))
)

(define-read-only (is-animal-registered (animal-id uint))
  (ok (is-some (map-get? animals { animal-id: animal-id })))
)

(define-read-only (get-animal-owner (animal-id uint))
  (match (map-get? animals { animal-id: animal-id })
    animal (ok (get owner animal))
    (err err-animal-not-found)
  )
)

(define-read-only (is-registry-active)
  (ok (var-get registry-active))
)

;; ---------------------------------------------
;; Private helpers
;; ---------------------------------------------
(define-private (add-animal-to-owner (owner principal) (animal-id uint))
  (let
    (
      (current-animals (default-to { animal-ids: (list) }
                        (map-get? owner-animals { owner: owner })))
      (updated-list (unwrap-panic (as-max-len?
                      (append (get animal-ids current-animals) animal-id)
                      u1000)))
    )
    (map-set owner-animals
      { owner: owner }
      { animal-ids: updated-list }
    )
  )
)


;; ---------------------------------------------
;; Public entry points
;; ---------------------------------------------
(define-public (register-animal
  (species (string-ascii 50))
  (breed (string-ascii 50))
  (birth-date uint)
  (maybe-microchip (optional (string-ascii 50)))
  (maybe-origin (optional (string-ascii 100)))
)
  (let
    (
      (new-id (+ (var-get animal-counter) u1))
      (caller tx-sender)
    )
    (asserts! (var-get registry-active) err-unauthorized)
    (asserts! (> (len species) u0) err-invalid-data)
    (asserts! (> (len breed) u0) err-invalid-data)

    (map-set animals
      { animal-id: new-id }
      {
        owner: caller,
        species: species,
        breed: breed,
        birth-date: birth-date,
        registration-date: burn-block-height,
        status: "active",
        microchip-id: maybe-microchip,
        origin-farm: maybe-origin
      }
    )

    (add-animal-to-owner caller new-id)
    (var-set animal-counter new-id)
    (ok new-id)
  )
)

(define-public (update-animal-status
  (animal-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (animal (unwrap! (map-get? animals { animal-id: animal-id }) err-animal-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner animal)) err-unauthorized)
    (asserts! (var-get registry-active) err-unauthorized)

    (ok (map-set animals
      { animal-id: animal-id }
      (merge animal { status: new-status })
    ))
  )
)

(define-public (add-animal-metadata
  (animal-id uint)
  (color (optional (string-ascii 30)))
  (weight-kg (optional uint))
  (gender (optional (string-ascii 10)))
  (parent-ids (optional (list 2 uint)))
  (notes (optional (string-ascii 500)))
)
  (let
    (
      (animal (unwrap! (map-get? animals { animal-id: animal-id }) err-animal-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner animal)) err-unauthorized)

    (ok (map-set animal-metadata
      { animal-id: animal-id }
      {
        color: color,
        weight-kg: weight-kg,
        gender: gender,
        parent-ids: parent-ids,
        notes: notes
      }
    ))
  )
)

(define-public (transfer-animal-ownership
  (animal-id uint)
  (new-owner principal)
)
  (let
    (
      (animal (unwrap! (map-get? animals { animal-id: animal-id }) err-animal-not-found))
      (caller tx-sender)
      (current-owner (get owner animal))
    )
    (asserts! (is-eq caller current-owner) err-unauthorized)
    (asserts! (not (is-eq new-owner current-owner)) err-invalid-data)
    (asserts! (var-get registry-active) err-unauthorized)

    ;; Add to new owner's list
    (add-animal-to-owner new-owner animal-id)

    ;; Update animal ownership record
    (ok (map-set animals
      { animal-id: animal-id }
      (merge animal { owner: new-owner })
    ))
  )
)

(define-public (update-animal-microchip
  (animal-id uint)
  (microchip-id (string-ascii 50))
)
  (let
    (
      (animal (unwrap! (map-get? animals { animal-id: animal-id }) err-animal-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner animal)) err-unauthorized)

    (ok (map-set animals
      { animal-id: animal-id }
      (merge animal { microchip-id: (some microchip-id) })
    ))
  )
)

;; Batch helper
(define-public (batch-register-animals
  (animals-data (list 50 {
    species: (string-ascii 50),
    breed: (string-ascii 50),
    birth-date: uint,
    microchip-id: (optional (string-ascii 50)),
    origin-farm: (optional (string-ascii 100))
  }))
)
  (begin
    (asserts! (var-get registry-active) err-unauthorized)
    (ok (map register-single-animal animals-data))
  )
)

(define-private (register-single-animal
  (animal-data {
    species: (string-ascii 50),
    breed: (string-ascii 50),
    birth-date: uint,
    microchip-id: (optional (string-ascii 50)),
    origin-farm: (optional (string-ascii 100))
  })
)
  (register-animal
    (get species animal-data)
    (get breed animal-data)
    (get birth-date animal-data)
    (get microchip-id animal-data)
    (get origin-farm animal-data)
  )
)

;; Admin controls
(define-public (toggle-registry-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set registry-active (not (var-get registry-active))))
  )
)
