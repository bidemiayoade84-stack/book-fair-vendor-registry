;; title: book_fair_vendor_registry
;; version: 1.0.0
;; summary: Smart contract for Book Fair Vendor Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var fair-admin principal tx-sender)
(define-data-var total-vendors uint u0)

(define-map vendors
  { vendor-id: uint }
  {
    owner: principal,
    business-name: (string-ascii 100),
    category: (string-ascii 50),
    booth-number: uint,
    registration-fee-paid: bool,
    created-at: uint,
    active: bool
  }
)

(define-map vendor-by-owner
  { owner: principal }
  { vendor-id: uint }
)

(define-map booth-assignments
  { booth-number: uint }
  { vendor-id: uint }
)

(define-public (register-vendor (business-name (string-ascii 100)) (category (string-ascii 50)))
  (let
    (
      (vendor-id (+ (var-get total-vendors) u1))
      (existing (map-get? vendor-by-owner { owner: tx-sender }))
    )
    (asserts! (is-none existing) (err ERR-ALREADY-REGISTERED))
    (map-set vendors
      { vendor-id: vendor-id }
      {
        owner: tx-sender,
        business-name: business-name,
        category: category,
        booth-number: u0,
        registration-fee-paid: false,
        created-at: burn-block-height,
        active: false
      }
    )
    (map-set vendor-by-owner { owner: tx-sender } { vendor-id: vendor-id })
    (var-set total-vendors vendor-id)
    (ok vendor-id)
  )
)

(define-public (assign-booth (vendor-id uint) (booth-number uint))
  (let
    (
      (vendor (map-get? vendors { vendor-id: vendor-id }))
    )
    (asserts! (is-eq tx-sender (var-get fair-admin)) (err ERR-UNAUTHORIZED))
    (asserts! (is-some vendor) (err ERR-NOT-FOUND))
    (map-set vendors
      { vendor-id: vendor-id }
      (merge (unwrap-panic vendor) { booth-number: booth-number })
    )
    (map-set booth-assignments { booth-number: booth-number } { vendor-id: vendor-id })
    (ok true)
  )
)

(define-public (confirm-registration-fee (vendor-id uint))
  (let
    (
      (vendor (map-get? vendors { vendor-id: vendor-id }))
    )
    (asserts! (is-some vendor) (err ERR-NOT-FOUND))
    (let
      (
        (v (unwrap-panic vendor))
      )
      (asserts! (is-eq (get owner v) tx-sender) (err ERR-UNAUTHORIZED))
      (map-set vendors
        { vendor-id: vendor-id }
        (merge v { registration-fee-paid: true, active: true })
      )
      (ok true)
    )
  )
)

(define-public (deactivate-vendor (vendor-id uint))
  (let
    (
      (vendor (map-get? vendors { vendor-id: vendor-id }))
    )
    (asserts! (is-eq tx-sender (var-get fair-admin)) (err ERR-UNAUTHORIZED))
    (asserts! (is-some vendor) (err ERR-NOT-FOUND))
    (map-set vendors
      { vendor-id: vendor-id }
      (merge (unwrap-panic vendor) { active: false })
    )
    (ok true)
  )
)

(define-read-only (get-vendor (vendor-id uint))
  (map-get? vendors { vendor-id: vendor-id })
)

(define-read-only (get-vendor-by-owner (owner principal))
  (map-get? vendor-by-owner { owner: owner })
)

(define-read-only (get-booth-vendor (booth-number uint))
  (map-get? booth-assignments { booth-number: booth-number })
)
