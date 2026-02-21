;; title: corporate_fleet_vehicle_registry
;; version: 1.0.0
;; summary: Smart contract for Corporate Fleet Vehicle Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-VEHICLE-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)

;; Data structures
(define-map vehicles
  { vin: (string-ascii 20) }
  {
    make: (string-ascii 50),
    model: (string-ascii 50),
    year: uint,
    license-plate: (string-ascii 20),
    status: (string-ascii 20),
    assigned-to: (optional principal),
    mileage: uint,
    registered-at: uint
  }
)

(define-map vehicle-owners
  { vin: (string-ascii 20) }
  { owner: principal }
)

(define-data-var total-vehicles uint u0)
(define-data-var contract-owner principal tx-sender)

;; Register a new vehicle
(define-public (register-vehicle (vin (string-ascii 20)) (make (string-ascii 50)) (model (string-ascii 50)) (year uint) (license-plate (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? vehicles { vin: vin })) (err ERR-VEHICLE-EXISTS))
    (map-set vehicles
      { vin: vin }
      {
        make: make,
        model: model,
        year: year,
        license-plate: license-plate,
        status: "active",
        assigned-to: none,
        mileage: u0,
        registered-at: burn-block-height
      }
    )
    (map-set vehicle-owners { vin: vin } { owner: tx-sender })
    (var-set total-vehicles (+ (var-get total-vehicles) u1))
    (ok true)
  )
)

;; Assign vehicle to employee
(define-public (assign-vehicle (vin (string-ascii 20)) (employee principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (let ((vehicle (map-get? vehicles { vin: vin })))
      (asserts! (is-some vehicle) (err ERR-NOT-FOUND))
      (map-set vehicles
        { vin: vin }
        (merge (unwrap-panic vehicle) { assigned-to: (some employee) })
      )
      (ok true)
    )
  )
)

;; Update vehicle mileage
(define-public (update-mileage (vin (string-ascii 20)) (new-mileage uint))
  (begin
    (let ((vehicle (map-get? vehicles { vin: vin })))
      (asserts! (is-some vehicle) (err ERR-NOT-FOUND))
      (asserts! (>= new-mileage (get mileage (unwrap-panic vehicle))) (err ERR-INVALID-STATUS))
      (map-set vehicles
        { vin: vin }
        (merge (unwrap-panic vehicle) { mileage: new-mileage })
      )
      (ok true)
    )
  )
)

;; Change vehicle status
(define-public (update-status (vin (string-ascii 20)) (new-status (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (let ((vehicle (map-get? vehicles { vin: vin })))
      (asserts! (is-some vehicle) (err ERR-NOT-FOUND))
      (map-set vehicles
        { vin: vin }
        (merge (unwrap-panic vehicle) { status: new-status })
      )
      (ok true)
    )
  )
)

;; Unassign vehicle from employee
(define-public (unassign-vehicle (vin (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (let ((vehicle (map-get? vehicles { vin: vin })))
      (asserts! (is-some vehicle) (err ERR-NOT-FOUND))
      (map-set vehicles
        { vin: vin }
        (merge (unwrap-panic vehicle) { assigned-to: none })
      )
      (ok true)
    )
  )
)

;; Read-only: Get vehicle details
(define-read-only (get-vehicle (vin (string-ascii 20)))
  (map-get? vehicles { vin: vin })
)

;; Read-only: Get vehicle owner
(define-read-only (get-vehicle-owner (vin (string-ascii 20)))
  (map-get? vehicle-owners { vin: vin })
)

;; Read-only: Get total registered vehicles
(define-read-only (get-total-vehicles)
  (ok (var-get total-vehicles))
)
