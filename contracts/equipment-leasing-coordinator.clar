;; Equipment Leasing Coordinator Smart Contract
;; Coordinate medical equipment leasing and rental agreements, manage lease terms,
;; track equipment utilization, optimize lease portfolios, and reduce healthcare capital costs

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_INVALID_EQUIPMENT (err u301))
(define-constant ERR_INVALID_LEASE (err u302))
(define-constant ERR_LEASE_ACTIVE (err u303))
(define-constant ERR_LEASE_EXPIRED (err u304))
(define-constant ERR_INSUFFICIENT_FUNDS (err u305))
(define-constant ERR_INVALID_FACILITY (err u306))
(define-constant ERR_EQUIPMENT_UNAVAILABLE (err u307))
(define-constant ERR_INVALID_UTILIZATION (err u308))

;; Equipment categories
(define-constant CAT_DIAGNOSTIC u1)
(define-constant CAT_SURGICAL u2)
(define-constant CAT_PATIENT_CARE u3)
(define-constant CAT_LABORATORY u4)
(define-constant CAT_IMAGING u5)
(define-constant CAT_THERAPEUTIC u6)

;; Equipment status types
(define-constant STATUS_AVAILABLE u1)
(define-constant STATUS_LEASED u2)
(define-constant STATUS_MAINTENANCE u3)
(define-constant STATUS_RETIRED u4)

;; Lease types
(define-constant LEASE_MONTHLY u1)
(define-constant LEASE_QUARTERLY u2)
(define-constant LEASE_ANNUAL u3)
(define-constant LEASE_MULTI_YEAR u4)

;; Facility types
(define-constant FACILITY_HOSPITAL u1)
(define-constant FACILITY_CLINIC u2)
(define-constant FACILITY_DIAGNOSTIC_CENTER u3)
(define-constant FACILITY_LABORATORY u4)
(define-constant FACILITY_RESEARCH u5)

;; Data Maps

;; Medical equipment registry
(define-map medical-equipment
  { equipment-id: uint }
  {
    name: (string-ascii 100),
    category: uint,
    manufacturer: (string-ascii 50),
    model: (string-ascii 50),
    serial-number: (string-ascii 50),
    purchase-price: uint,
    current-value: uint,
    monthly-lease-rate: uint,
    status: uint,
    location: (string-ascii 100),
    last-maintenance: uint,
    utilization-hours: uint,
    total-lease-revenue: uint,
    regulatory-certifications: (list 10 (string-ascii 20)),
    is-shareable: bool
  }
)

;; Healthcare facility profiles
(define-map healthcare-facilities
  { facility-id: uint }
  {
    name: (string-ascii 100),
    facility-type: uint,
    address: (string-ascii 200),
    contact-info: (string-ascii 100),
    license-number: (string-ascii 50),
    credit-rating: uint, ;; 1-100
    active-leases: (list 50 uint),
    total-lease-value: uint,
    payment-history-score: uint,
    preferred-terms: uint,
    specializations: (list 10 uint)
  }
)

;; Lease agreements
(define-map lease-agreements
  { lease-id: uint }
  {
    equipment-id: uint,
    facility-id: uint,
    lease-type: uint,
    start-date: uint,
    end-date: uint,
    monthly-payment: uint,
    security-deposit: uint,
    total-value: uint,
    payment-status: uint, ;; 1: current, 2: late, 3: default
    utilization-target: uint,
    actual-utilization: uint,
    auto-renewal: bool,
    early-termination-fee: uint,
    maintenance-included: bool
  }
)

;; Equipment utilization tracking
(define-map utilization-records
  { equipment-id: uint, period: uint }
  {
    usage-hours: uint,
    efficiency-rating: uint, ;; 1-100
    patient-count: uint,
    procedure-count: uint,
    revenue-generated: uint,
    downtime-hours: uint,
    maintenance-hours: uint,
    utilization-percentage: uint
  }
)

;; Lease portfolio analytics
(define-map portfolio-analytics
  { period: uint, facility-id: uint }
  {
    active-leases: uint,
    total-lease-value: uint,
    average-utilization: uint,
    revenue-per-hour: uint,
    cost-savings-vs-purchase: uint,
    equipment-uptime: uint,
    lease-renewals: uint,
    satisfaction-score: uint
  }
)

;; Equipment sharing pools
(define-map sharing-pools
  { pool-id: uint }
  {
    name: (string-ascii 50),
    equipment-category: uint,
    participating-facilities: (list 20 uint),
    shared-equipment: (list 30 uint),
    usage-schedule: (list 168 uint), ;; Weekly hour slots
    coordinator-facility: uint,
    cost-sharing-model: uint,
    minimum-utilization: uint
  }
)

;; Financial tracking
(define-map financial-records
  { record-id: uint }
  {
    lease-id: uint,
    payment-date: uint,
    amount: uint,
    payment-type: uint, ;; 1: lease, 2: deposit, 3: penalty, 4: maintenance
    payment-method: uint,
    late-fee: uint,
    discount-applied: uint,
    payment-reference: (string-ascii 50)
  }
)

;; Market pricing data
(define-map market-pricing
  { equipment-category: uint, period: uint }
  {
    average-lease-rate: uint,
    market-demand: uint, ;; 1-100
    supply-availability: uint,
    price-trend: int, ;; Positive for increasing, negative for decreasing
    utilization-benchmark: uint,
    roi-benchmark: uint
  }
)

;; Global system variables
(define-data-var next-equipment-id uint u1)
(define-data-var next-facility-id uint u1)
(define-data-var next-lease-id uint u1)
(define-data-var next-pool-id uint u1)
(define-data-var next-record-id uint u1)
(define-data-var lease-default-penalty uint u500) ;; Default penalty amount
(define-data-var utilization-threshold uint u70) ;; Minimum utilization percentage
(define-data-var system-active bool true)

;; Private Functions

;; Calculate monthly lease rate based on equipment value and utilization
(define-private (calculate-lease-rate (purchase-price uint) (expected-utilization uint) (lease-term uint))
  (let (
    (base-rate (/ (* purchase-price u5) u100)) ;; 5% of purchase price as base
    (utilization-multiplier (if (>= expected-utilization u80) u120 u100))
    (term-discount (if (>= lease-term u12) u90 u100)) ;; 10% discount for annual+ leases
  )
    (/ (* base-rate utilization-multiplier term-discount) (* u100 u100))
  )
)

;; Calculate total lease value
(define-private (calculate-total-lease-value (monthly-rate uint) (lease-term uint))
  (* monthly-rate lease-term)
)

;; Check equipment availability for lease
(define-private (check-equipment-availability (equipment-id uint) (start-date uint) (end-date uint))
  (match (map-get? medical-equipment { equipment-id: equipment-id })
    equipment
    (and
      (is-eq (get status equipment) STATUS_AVAILABLE)
      (> end-date start-date)
      (> start-date stacks-block-height)
    )
    false
  )
)

;; Calculate utilization percentage
(define-private (calculate-utilization-percentage (usage-hours uint) (total-available-hours uint))
  (if (is-eq total-available-hours u0)
    u0
    (/ (* usage-hours u100) total-available-hours)
  )
)

;; Validate facility credit rating
(define-private (validate-facility-credit (facility-id uint) (lease-value uint))
  (match (map-get? healthcare-facilities { facility-id: facility-id })
    facility
    (let (
      (credit-rating (get credit-rating facility))
      (credit-limit (* credit-rating u1000)) ;; Credit limit based on rating
      (current-exposure (get total-lease-value facility))
    )
      (<= (+ current-exposure lease-value) credit-limit)
    )
    false
  )
)

;; Calculate cost savings vs purchase
(define-private (calculate-cost-savings (lease-total uint) (purchase-price uint) (utilization-rate uint))
  (let (
    (effective-purchase-cost (/ (* purchase-price utilization-rate) u100))
    (savings (if (> effective-purchase-cost lease-total) 
                 (- effective-purchase-cost lease-total)
                 u0))
  )
    savings
  )
)

;; Public Functions

;; Register new medical equipment
(define-public (register-medical-equipment
    (name (string-ascii 100))
    (category uint)
    (manufacturer (string-ascii 50))
    (model (string-ascii 50))
    (serial-number (string-ascii 50))
    (purchase-price uint)
    (monthly-lease-rate uint)
    (location (string-ascii 100))
    (regulatory-certifications (list 10 (string-ascii 20)))
    (is-shareable bool)
  )
  (let (
    (equipment-id (var-get next-equipment-id))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= category u6) ERR_INVALID_EQUIPMENT)
    (asserts! (> purchase-price u0) ERR_INVALID_EQUIPMENT)
    (asserts! (> monthly-lease-rate u0) ERR_INVALID_EQUIPMENT)
    
    (map-set medical-equipment
      { equipment-id: equipment-id }
      {
        name: name,
        category: category,
        manufacturer: manufacturer,
        model: model,
        serial-number: serial-number,
        purchase-price: purchase-price,
        current-value: purchase-price,
        monthly-lease-rate: monthly-lease-rate,
        status: STATUS_AVAILABLE,
        location: location,
        last-maintenance: stacks-block-height,
        utilization-hours: u0,
        total-lease-revenue: u0,
        regulatory-certifications: regulatory-certifications,
        is-shareable: is-shareable
      }
    )
    
    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

;; Register healthcare facility
(define-public (register-healthcare-facility
    (name (string-ascii 100))
    (facility-type uint)
    (address (string-ascii 200))
    (contact-info (string-ascii 100))
    (license-number (string-ascii 50))
    (credit-rating uint)
    (specializations (list 10 uint))
  )
  (let (
    (facility-id (var-get next-facility-id))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= facility-type u5) ERR_INVALID_FACILITY)
    (asserts! (<= credit-rating u100) ERR_INVALID_FACILITY)
    
    (map-set healthcare-facilities
      { facility-id: facility-id }
      {
        name: name,
        facility-type: facility-type,
        address: address,
        contact-info: contact-info,
        license-number: license-number,
        credit-rating: credit-rating,
        active-leases: (list),
        total-lease-value: u0,
        payment-history-score: u100, ;; Start with perfect score
        preferred-terms: LEASE_MONTHLY,
        specializations: specializations
      }
    )
    
    (var-set next-facility-id (+ facility-id u1))
    (ok facility-id)
  )
)

;; Create lease agreement
(define-public (create-lease-agreement
    (equipment-id uint)
    (facility-id uint)
    (lease-type uint)
    (lease-term-months uint)
    (utilization-target uint)
    (auto-renewal bool)
    (maintenance-included bool)
  )
  (let (
    (lease-id (var-get next-lease-id))
    (equipment-data (unwrap! (map-get? medical-equipment { equipment-id: equipment-id }) ERR_INVALID_EQUIPMENT))
    (facility-data (unwrap! (map-get? healthcare-facilities { facility-id: facility-id }) ERR_INVALID_FACILITY))
    (monthly-rate (get monthly-lease-rate equipment-data))
    (start-date stacks-block-height)
    (end-date (+ start-date (* lease-term-months u144))) ;; Approximate blocks per month
    (total-value (calculate-total-lease-value monthly-rate lease-term-months))
    (security-deposit (/ monthly-rate u2)) ;; Half month deposit
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= lease-type u4) ERR_INVALID_LEASE)
    (asserts! (> lease-term-months u0) ERR_INVALID_LEASE)
    (asserts! (<= utilization-target u100) ERR_INVALID_UTILIZATION)
    (asserts! (check-equipment-availability equipment-id start-date end-date) ERR_EQUIPMENT_UNAVAILABLE)
    (asserts! (validate-facility-credit facility-id total-value) ERR_INSUFFICIENT_FUNDS)
    
    ;; Create lease agreement
    (map-set lease-agreements
      { lease-id: lease-id }
      {
        equipment-id: equipment-id,
        facility-id: facility-id,
        lease-type: lease-type,
        start-date: start-date,
        end-date: end-date,
        monthly-payment: monthly-rate,
        security-deposit: security-deposit,
        total-value: total-value,
        payment-status: u1, ;; Current
        utilization-target: utilization-target,
        actual-utilization: u0,
        auto-renewal: auto-renewal,
        early-termination-fee: (/ total-value u4), ;; 25% of total value
        maintenance-included: maintenance-included
      }
    )
    
    ;; Update equipment status
    (map-set medical-equipment
      { equipment-id: equipment-id }
      (merge equipment-data { status: STATUS_LEASED })
    )
    
    ;; Update facility lease list
    (map-set healthcare-facilities
      { facility-id: facility-id }
      (merge facility-data 
        { 
          active-leases: (unwrap-panic (as-max-len? (append (get active-leases facility-data) lease-id) u50)),
          total-lease-value: (+ (get total-lease-value facility-data) total-value)
        }
      )
    )
    
    (var-set next-lease-id (+ lease-id u1))
    (ok lease-id)
  )
)

;; Record equipment utilization
(define-public (record-utilization
    (equipment-id uint)
    (period uint)
    (usage-hours uint)
    (patient-count uint)
    (procedure-count uint)
    (revenue-generated uint)
    (downtime-hours uint)
  )
  (let (
    (total-hours (+ usage-hours downtime-hours))
    (utilization-percentage (calculate-utilization-percentage usage-hours total-hours))
    (efficiency-rating (if (> procedure-count u0) (/ (* patient-count u100) procedure-count) u0))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? medical-equipment { equipment-id: equipment-id })) ERR_INVALID_EQUIPMENT)
    (asserts! (<= utilization-percentage u100) ERR_INVALID_UTILIZATION)
    
    (map-set utilization-records
      { equipment-id: equipment-id, period: period }
      {
        usage-hours: usage-hours,
        efficiency-rating: efficiency-rating,
        patient-count: patient-count,
        procedure-count: procedure-count,
        revenue-generated: revenue-generated,
        downtime-hours: downtime-hours,
        maintenance-hours: u0, ;; To be updated by maintenance contract
        utilization-percentage: utilization-percentage
      }
    )
    
    (ok utilization-percentage)
  )
)

;; Create equipment sharing pool
(define-public (create-sharing-pool
    (name (string-ascii 50))
    (equipment-category uint)
    (participating-facilities (list 20 uint))
    (coordinator-facility uint)
    (minimum-utilization uint)
  )
  (let (
    (pool-id (var-get next-pool-id))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= equipment-category u6) ERR_INVALID_EQUIPMENT)
    (asserts! (<= minimum-utilization u100) ERR_INVALID_UTILIZATION)
    (asserts! (is-some (map-get? healthcare-facilities { facility-id: coordinator-facility })) ERR_INVALID_FACILITY)
    
    (map-set sharing-pools
      { pool-id: pool-id }
      {
        name: name,
        equipment-category: equipment-category,
        participating-facilities: participating-facilities,
        shared-equipment: (list),
        usage-schedule: (list), ;; Initialize empty schedule
        coordinator-facility: coordinator-facility,
        cost-sharing-model: u1, ;; Equal sharing model
        minimum-utilization: minimum-utilization
      }
    )
    
    (var-set next-pool-id (+ pool-id u1))
    (ok pool-id)
  )
)

;; Calculate lease portfolio ROI
(define-public (calculate-portfolio-roi
    (facility-id uint)
    (period uint)
  )
  (let (
    (facility-data (unwrap! (map-get? healthcare-facilities { facility-id: facility-id }) ERR_INVALID_FACILITY))
    (total-lease-cost (get total-lease-value facility-data))
    ;; Simplified ROI calculation - in practice would aggregate actual revenue data
    (estimated-revenue (* total-lease-cost u150)) ;; Assume 150% revenue generation
    (roi-percentage (if (> total-lease-cost u0) 
                      (/ (* (- estimated-revenue total-lease-cost) u100) total-lease-cost)
                      u0))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set portfolio-analytics
      { period: period, facility-id: facility-id }
      {
        active-leases: (len (get active-leases facility-data)),
        total-lease-value: total-lease-cost,
        average-utilization: u75, ;; Placeholder - would calculate from actual data
        revenue-per-hour: u100, ;; Placeholder
        cost-savings-vs-purchase: (calculate-cost-savings total-lease-cost (* total-lease-cost u2) u75),
        equipment-uptime: u95, ;; Placeholder
        lease-renewals: u0, ;; To be tracked
        satisfaction-score: u85 ;; Placeholder
      }
    )
    
    (ok roi-percentage)
  )
)

;; Update equipment status
(define-public (update-equipment-status
    (equipment-id uint)
    (new-status uint)
    (location (string-ascii 100))
  )
  (let (
    (equipment-data (unwrap! (map-get? medical-equipment { equipment-id: equipment-id }) ERR_INVALID_EQUIPMENT))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= new-status u4) ERR_INVALID_EQUIPMENT)
    
    (map-set medical-equipment
      { equipment-id: equipment-id }
      (merge equipment-data 
        {
          status: new-status,
          location: location
        }
      )
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-equipment-info (equipment-id uint))
  (map-get? medical-equipment { equipment-id: equipment-id })
)

(define-read-only (get-facility-info (facility-id uint))
  (map-get? healthcare-facilities { facility-id: facility-id })
)

(define-read-only (get-lease-agreement (lease-id uint))
  (map-get? lease-agreements { lease-id: lease-id })
)

(define-read-only (get-utilization-record (equipment-id uint) (period uint))
  (map-get? utilization-records { equipment-id: equipment-id, period: period })
)

(define-read-only (get-sharing-pool (pool-id uint))
  (map-get? sharing-pools { pool-id: pool-id })
)

(define-read-only (get-portfolio-analytics (period uint) (facility-id uint))
  (map-get? portfolio-analytics { period: period, facility-id: facility-id })
)

(define-read-only (get-system-stats)
  {
    next-equipment-id: (var-get next-equipment-id),
    next-facility-id: (var-get next-facility-id),
    next-lease-id: (var-get next-lease-id),
    next-pool-id: (var-get next-pool-id),
    lease-default-penalty: (var-get lease-default-penalty),
    utilization-threshold: (var-get utilization-threshold),
    system-active: (var-get system-active)
  }
)
