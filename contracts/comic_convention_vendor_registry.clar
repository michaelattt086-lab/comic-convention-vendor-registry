;; title: comic_convention_vendor_registry
;; version: 1.0.0
;; summary: Smart contract for Comic Convention Vendor Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-INPUT u400)

(define-map vendors
  { vendor-id: uint }
  {
    name: (string-ascii 100),
    booth-number: uint,
    category: (string-ascii 50),
    contact: (string-ascii 100),
    registered-at: uint,
    is-active: bool
  }
)

(define-map vendor-approvals
  { vendor-id: uint }
  {
    approved-by: principal,
    approval-date: uint,
    status: (string-ascii 20)
  }
)

(define-data-var vendor-counter uint u0)
(define-data-var convention-manager principal tx-sender)

(define-public (register-vendor (name (string-ascii 100)) (booth uint) (category (string-ascii 50)) (contact (string-ascii 100)))
  (let
    (
      (vendor-id (+ (var-get vendor-counter) u1))
    )
    (match (map-get? vendors { vendor-id: vendor-id })
      vendor (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set vendors
          { vendor-id: vendor-id }
          {
            name: name,
            booth-number: booth,
            category: category,
            contact: contact,
            registered-at: burn-block-height,
            is-active: false
          }
        )
        (var-set vendor-counter vendor-id)
        (ok vendor-id)
      )
    )
  )
)

(define-public (approve-vendor (vendor-id uint))
  (if (not (is-eq tx-sender (var-get convention-manager)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? vendors { vendor-id: vendor-id })
      vendor (begin
        (map-set vendor-approvals
          { vendor-id: vendor-id }
          {
            approved-by: tx-sender,
            approval-date: burn-block-height,
            status: "approved"
          }
        )
        (map-set vendors
          { vendor-id: vendor-id }
          (merge vendor { is-active: true })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-vendor (vendor-id uint))
  (if (not (is-eq tx-sender (var-get convention-manager)))
    (err ERR-UNAUTHORIZED)
    (match (map-get? vendors { vendor-id: vendor-id })
      vendor (begin
        (map-set vendors
          { vendor-id: vendor-id }
          (merge vendor { is-active: false })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-vendor-contact (vendor-id uint) (new-contact (string-ascii 100)))
  (match (map-get? vendors { vendor-id: vendor-id })
    vendor (if (is-eq tx-sender (var-get convention-manager))
      (begin
        (map-set vendors
          { vendor-id: vendor-id }
          (merge vendor { contact: new-contact })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-vendor (vendor-id uint))
  (map-get? vendors { vendor-id: vendor-id })
)

(define-read-only (get-vendor-approval (vendor-id uint))
  (map-get? vendor-approvals { vendor-id: vendor-id })
)

(define-read-only (get-total-vendors)
  (var-get vendor-counter)
)
