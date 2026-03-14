;; title: brake_shop_service_registry
;; version: 1.0.0
;; summary: Smart contract for Brake Shop Service Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-SHOP-EXISTS u409)
(define-constant ERR-SERVICE-NOT-FOUND u405)

(define-data-var total-shops uint u0)
(define-data-var total-services uint u0)

(define-map shops
  { shop-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    location: (string-ascii 128),
    phone: (string-ascii 20),
    created-at: uint,
    active: bool
  }
)

(define-map services
  { service-id: uint }
  {
    shop-id: uint,
    service-name: (string-ascii 64),
    price: uint,
    duration-minutes: uint,
    created-at: uint
  }
)

(define-map shop-owner-index
  { owner: principal }
  { shop-id: uint }
)

(define-public (register-shop (name (string-ascii 64)) (location (string-ascii 128)) (phone (string-ascii 20)))
  (let ((shop-id (+ (var-get total-shops) u1)))
    (if (is-some (map-get? shop-owner-index { owner: tx-sender }))
      (err ERR-SHOP-EXISTS)
      (begin
        (map-set shops
          { shop-id: shop-id }
          {
            owner: tx-sender,
            name: name,
            location: location,
            phone: phone,
            created-at: burn-block-height,
            active: true
          }
        )
        (map-set shop-owner-index { owner: tx-sender } { shop-id: shop-id })
        (var-set total-shops shop-id)
        (ok shop-id)
      )
    )
  )
)

(define-public (add-service (shop-id uint) (service-name (string-ascii 64)) (price uint) (duration-minutes uint))
  (let ((shop-data (map-get? shops { shop-id: shop-id })))
    (if (is-none shop-data)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! shop-data (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (let ((service-id (+ (var-get total-services) u1)))
          (map-set services
            { service-id: service-id }
            {
              shop-id: shop-id,
              service-name: service-name,
              price: price,
              duration-minutes: duration-minutes,
              created-at: burn-block-height
            }
          )
          (var-set total-services service-id)
          (ok service-id)
        )
      )
    )
  )
)

(define-public (update-shop-status (shop-id uint) (active bool))
  (let ((shop-data (map-get? shops { shop-id: shop-id })))
    (if (is-none shop-data)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! shop-data (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set shops
            { shop-id: shop-id }
            (merge (unwrap! shop-data (err ERR-NOT-FOUND)) { active: active })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (update-service-price (service-id uint) (new-price uint))
  (let ((service-data (map-get? services { service-id: service-id })))
    (if (is-none service-data)
      (err ERR-SERVICE-NOT-FOUND)
      (let ((shop-id (get shop-id (unwrap! service-data (err ERR-SERVICE-NOT-FOUND))))
            (shop-data (map-get? shops { shop-id: shop-id })))
        (if (not (is-eq (get owner (unwrap! shop-data (err ERR-NOT-FOUND))) tx-sender))
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set services
              { service-id: service-id }
              (merge (unwrap! service-data (err ERR-SERVICE-NOT-FOUND)) { price: new-price })
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-read-only (get-shop (shop-id uint))
  (map-get? shops { shop-id: shop-id })
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-shop-by-owner (owner principal))
  (map-get? shop-owner-index { owner: owner })
)
