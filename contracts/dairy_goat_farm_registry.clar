;; title: dairy_goat_farm_registry
;; version: 1.0.0
;; summary: Smart contract for Dairy Goat Farm Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map farms
  { farm-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    herd-size: uint,
    created-at: uint,
    milk-production-liters: uint
  }
)

(define-map goats
  { goat-id: uint }
  {
    farm-id: uint,
    breed: (string-ascii 50),
    age-months: uint,
    milk-yield-liters: uint,
    health-status: (string-ascii 20),
    registered-at: uint
  }
)

(define-map farm-counter
  { counter-key: (string-ascii 10) }
  { value: uint }
)

(define-map goat-counter
  { counter-key: (string-ascii 10) }
  { value: uint }
)

(define-data-var total-farms uint u0)
(define-data-var total-goats uint u0)

(define-private (get-next-farm-id)
  (let ((current (default-to { value: u0 } (map-get? farm-counter { counter-key: "id" }))))
    (+ (get value current) u1)
  )
)

(define-private (get-next-goat-id)
  (let ((current (default-to { value: u0 } (map-get? goat-counter { counter-key: "id" }))))
    (+ (get value current) u1)
  )
)

(define-public (register-farm (name (string-ascii 100)) (location (string-ascii 200)) (herd-size uint))
  (let ((farm-id (get-next-farm-id)))
    (if (> herd-size u0)
      (begin
        (map-set farms
          { farm-id: farm-id }
          {
            owner: tx-sender,
            name: name,
            location: location,
            herd-size: herd-size,
            created-at: burn-block-height,
            milk-production-liters: u0
          }
        )
        (map-set farm-counter { counter-key: "id" } { value: farm-id })
        (var-set total-farms (+ (var-get total-farms) u1))
        (ok farm-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (register-goat (farm-id uint) (breed (string-ascii 50)) (age-months uint) (milk-yield-liters uint))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (if (is-eq (get owner (unwrap-panic farm)) tx-sender)
        (let ((goat-id (get-next-goat-id)))
          (begin
            (map-set goats
              { goat-id: goat-id }
              {
                farm-id: farm-id,
                breed: breed,
                age-months: age-months,
                milk-yield-liters: milk-yield-liters,
                health-status: "healthy",
                registered-at: burn-block-height
              }
            )
            (map-set goat-counter { counter-key: "id" } { value: goat-id })
            (var-set total-goats (+ (var-get total-goats) u1))
            (ok goat-id)
          )
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-milk-production (farm-id uint) (new-production uint))
  (let ((farm (map-get? farms { farm-id: farm-id })))
    (if (is-some farm)
      (if (is-eq (get owner (unwrap-panic farm)) tx-sender)
        (begin
          (map-set farms
            { farm-id: farm-id }
            (merge (unwrap-panic farm) { milk-production-liters: new-production })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-goat-health (goat-id uint) (health-status (string-ascii 20)))
  (let ((goat (map-get? goats { goat-id: goat-id })))
    (if (is-some goat)
      (let ((farm (map-get? farms { farm-id: (get farm-id (unwrap-panic goat)) })))
        (if (is-eq (get owner (unwrap-panic farm)) tx-sender)
          (begin
            (map-set goats
              { goat-id: goat-id }
              (merge (unwrap-panic goat) { health-status: health-status })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-farm (farm-id uint))
  (map-get? farms { farm-id: farm-id })
)

(define-read-only (get-goat (goat-id uint))
  (map-get? goats { goat-id: goat-id })
)

(define-read-only (get-farm-stats)
  { total-farms: (var-get total-farms), total-goats: (var-get total-goats) }
)
