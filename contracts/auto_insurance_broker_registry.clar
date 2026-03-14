;; title: auto_insurance_broker_registry
;; version: 1.0.0
;; summary: Smart contract for Auto Insurance Broker Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-brokers uint u0)

(define-map brokers
  { broker-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    email: (string-ascii 100),
    registered-at: uint,
    active: bool
  }
)

(define-map broker-by-license
  { license: (string-ascii 50) }
  { broker-id: uint }
)

(define-map broker-performance
  { broker-id: uint }
  {
    policies-sold: uint,
    customer-rating: uint,
    complaints: uint
  }
)

(define-map broker-certifications
  { broker-id: uint }
  {
    certified: bool,
    cert-expiry: uint
  }
)

(define-read-only (get-broker (broker-id uint))
  (map-get? brokers { broker-id: broker-id })
)

(define-read-only (get-broker-performance (broker-id uint))
  (map-get? broker-performance { broker-id: broker-id })
)

(define-read-only (get-total-brokers)
  (ok (var-get total-brokers))
)

(define-public (register-broker (name (string-ascii 100)) (license (string-ascii 50)) (email (string-ascii 100)))
  (let
    (
      (broker-id (+ (var-get total-brokers) u1))
      (existing-license (map-get? broker-by-license { license: license }))
    )
    (asserts! (is-none existing-license) (err ERR-ALREADY-EXISTS))
    (asserts! (> (len name) u0) (err ERR-INVALID-INPUT))
    (map-set brokers
      { broker-id: broker-id }
      {
        owner: tx-sender,
        name: name,
        license-number: license,
        email: email,
        registered-at: burn-block-height,
        active: true
      }
    )
    (map-set broker-by-license
      { license: license }
      { broker-id: broker-id }
    )
    (map-set broker-performance
      { broker-id: broker-id }
      {
        policies-sold: u0,
        customer-rating: u0,
        complaints: u0
      }
    )
    (map-set broker-certifications
      { broker-id: broker-id }
      {
        certified: false,
        cert-expiry: u0
      }
    )
    (var-set total-brokers broker-id)
    (ok broker-id)
  )
)

(define-public (update-broker-performance (broker-id uint) (policies uint) (rating uint) (complaints uint))
  (let ((broker (map-get? brokers { broker-id: broker-id })))
    (asserts! (is-some broker) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (map-set broker-performance
      { broker-id: broker-id }
      {
        policies-sold: policies,
        customer-rating: rating,
        complaints: complaints
      }
    )
    (ok true)
  )
)

(define-public (certify-broker (broker-id uint) (expiry-block uint))
  (let ((broker (map-get? brokers { broker-id: broker-id })))
    (asserts! (is-some broker) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (map-set broker-certifications
      { broker-id: broker-id }
      {
        certified: true,
        cert-expiry: expiry-block
      }
    )
    (ok true)
  )
)

(define-public (deactivate-broker (broker-id uint))
  (let ((broker (map-get? brokers { broker-id: broker-id })))
    (asserts! (is-some broker) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (map-set brokers
      { broker-id: broker-id }
      (merge (unwrap! broker (err ERR-NOT-FOUND)) { active: false })
    )
    (ok true)
  )
)
