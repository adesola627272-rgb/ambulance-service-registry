;; title: ambulance_service_registry
;; version: 1.0.0
;; summary: Smart contract for Ambulance Service Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var service-counter uint u0)
(define-data-var admin principal tx-sender)

(define-map ambulance-services
  { service-id: uint }
  {
    name: (string-ascii 100),
    operator: principal,
    phone: (string-ascii 20),
    status: (string-ascii 20),
    vehicles: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map service-locations
  { service-id: uint }
  {
    latitude: int,
    longitude: int,
    address: (string-ascii 150),
    coverage-radius: uint
  }
)

(define-map operator-services
  { operator: principal }
  { service-ids: (list 50 uint) }
)

(define-read-only (get-service (service-id uint))
  (map-get? ambulance-services { service-id: service-id })
)

(define-read-only (get-service-location (service-id uint))
  (map-get? service-locations { service-id: service-id })
)

(define-read-only (get-operator-services (operator principal))
  (map-get? operator-services { operator: operator })
)

(define-public (register-service
  (name (string-ascii 100))
  (phone (string-ascii 20))
  (vehicles uint)
  (latitude int)
  (longitude int)
  (address (string-ascii 150))
  (coverage-radius uint)
)
  (let
    (
      (service-id (+ (var-get service-counter) u1))
      (caller tx-sender)
    )
    (if (> vehicles u0)
      (begin
        (map-set ambulance-services
          { service-id: service-id }
          {
            name: name,
            operator: caller,
            phone: phone,
            status: "active",
            vehicles: vehicles,
            created-at: burn-block-height,
            updated-at: burn-block-height
          }
        )
        (map-set service-locations
          { service-id: service-id }
          {
            latitude: latitude,
            longitude: longitude,
            address: address,
            coverage-radius: coverage-radius
          }
        )
        (var-set service-counter service-id)
        (ok service-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-service-status
  (service-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (service (map-get? ambulance-services { service-id: service-id }))
    )
    (match service
      service-data
      (if (is-eq (get operator service-data) tx-sender)
        (begin
          (map-set ambulance-services
            { service-id: service-id }
            (merge service-data { status: new-status, updated-at: burn-block-height })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-vehicles (service-id uint) (new-count uint))
  (let
    (
      (service (map-get? ambulance-services { service-id: service-id }))
    )
    (match service
      service-data
      (if (is-eq (get operator service-data) tx-sender)
        (begin
          (map-set ambulance-services
            { service-id: service-id }
            (merge service-data { vehicles: new-count, updated-at: burn-block-height })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-location
  (service-id uint)
  (latitude int)
  (longitude int)
  (coverage-radius uint)
)
  (let
    (
      (service (map-get? ambulance-services { service-id: service-id }))
    )
    (match service
      service-data
      (if (is-eq (get operator service-data) tx-sender)
        (begin
          (map-set service-locations
            { service-id: service-id }
            (merge
              (unwrap! (map-get? service-locations { service-id: service-id }) (err ERR-NOT-FOUND))
              { latitude: latitude, longitude: longitude, coverage-radius: coverage-radius }
            )
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)
