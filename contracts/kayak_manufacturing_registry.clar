;; title: kayak_manufacturing_registry
;; version: 1.0.0
;; summary: Smart contract for Kayak Manufacturing Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var next-kayak-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-map kayaks
  { id: uint }
  {
    manufacturer: principal,
    model: (string-ascii 50),
    color: (string-ascii 30),
    length-cm: uint,
    weight-kg: uint,
    material: (string-ascii 30),
    serial-number: (string-ascii 50),
    created-at: uint,
    production-year: uint
  }
)

(define-map manufacturer-registry
  { address: principal }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    registered-at: uint,
    kayak-count: uint
  }
)

(define-map quality-certifications
  { kayak-id: uint }
  {
    certified: bool,
    certification-date: uint,
    certifier: principal,
    notes: (string-ascii 200)
  }
)

(define-public (register-manufacturer (name (string-ascii 100)) (location (string-ascii 100)))
  (let ((manufacturer tx-sender))
    (if (is-some (map-get? manufacturer-registry { address: manufacturer }))
      (err ERR-ALREADY-EXISTS)
      (ok (map-set manufacturer-registry
        { address: manufacturer }
        {
          name: name,
          location: location,
          registered-at: burn-block-height,
          kayak-count: u0
        }
      ))
    )
  )
)

(define-public (register-kayak
  (model (string-ascii 50))
  (color (string-ascii 30))
  (length-cm uint)
  (weight-kg uint)
  (material (string-ascii 30))
  (serial-number (string-ascii 50))
  (production-year uint)
)
  (let ((kayak-id (var-get next-kayak-id)))
    (if (is-none (map-get? manufacturer-registry { address: tx-sender }))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set kayaks
          { id: kayak-id }
          {
            manufacturer: tx-sender,
            model: model,
            color: color,
            length-cm: length-cm,
            weight-kg: weight-kg,
            material: material,
            serial-number: serial-number,
            created-at: burn-block-height,
            production-year: production-year
          }
        )
        (var-set next-kayak-id (+ kayak-id u1))
        (ok kayak-id)
      )
    )
  )
)

(define-public (certify-kayak (kayak-id uint) (notes (string-ascii 200)))
  (if (is-none (map-get? kayaks { id: kayak-id }))
    (err ERR-NOT-FOUND)
    (ok (map-set quality-certifications
      { kayak-id: kayak-id }
      {
        certified: true,
        certification-date: burn-block-height,
        certifier: tx-sender,
        notes: notes
      }
    ))
  )
)

(define-public (update-kayak-color (kayak-id uint) (new-color (string-ascii 30)))
  (match (map-get? kayaks { id: kayak-id })
    kayak-data
      (if (is-eq (get manufacturer kayak-data) tx-sender)
        (ok (map-set kayaks
          { id: kayak-id }
          (merge kayak-data { color: new-color })
        ))
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-kayak-info (kayak-id uint))
  (map-get? kayaks { id: kayak-id })
)

(define-read-only (get-manufacturer-info (address principal))
  (map-get? manufacturer-registry { address: address })
)

(define-read-only (get-kayak-certification (kayak-id uint))
  (map-get? quality-certifications { kayak-id: kayak-id })
)
