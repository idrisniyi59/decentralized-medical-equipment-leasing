;; Maintenance Contract Manager Smart Contract
;; Manage medical equipment maintenance contracts and service agreements, coordinate service delivery,
;; track maintenance performance, ensure equipment reliability, and optimize service costs

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_INVALID_CONTRACT (err u401))
(define-constant ERR_INVALID_EQUIPMENT (err u402))
(define-constant ERR_INVALID_VENDOR (err u403))
(define-constant ERR_MAINTENANCE_OVERDUE (err u404))
(define-constant ERR_SERVICE_INCOMPLETE (err u405))
(define-constant ERR_INVALID_SLA (err u406))
(define-constant ERR_CONTRACT_EXPIRED (err u407))
(define-constant ERR_INSUFFICIENT_RATING (err u408))

;; Contract types
(define-constant CONTRACT_PREVENTIVE u1)
(define-constant CONTRACT_CORRECTIVE u2)
(define-constant CONTRACT_COMPREHENSIVE u3)
(define-constant CONTRACT_ON_DEMAND u4)

;; Service priorities
(define-constant PRIORITY_ROUTINE u1)
(define-constant PRIORITY_URGENT u2)
(define-constant PRIORITY_EMERGENCY u3)
(define-constant PRIORITY_CRITICAL u4)

;; Service status types
(define-constant STATUS_SCHEDULED u1)
(define-constant STATUS_IN_PROGRESS u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_CANCELLED u4)
(define-constant STATUS_FAILED u5)

;; Equipment criticality levels
(define-constant CRITICAL_LIFE_SUPPORT u1)
(define-constant CRITICAL_HIGH u2)
(define-constant CRITICAL_MEDIUM u3)
(define-constant CRITICAL_LOW u4)

;; Vendor certification types
(define-constant CERT_MANUFACTURER u1)
(define-constant CERT_AUTHORIZED u2)
(define-constant CERT_THIRD_PARTY u3)
(define-constant CERT_INTERNAL u4)

;; Data Maps

;; Service vendor registry
(define-map service-vendors
  { vendor-id: uint }
  {
    name: (string-ascii 100),
    contact-info: (string-ascii 200),
    certification-type: uint,
    specializations: (list 10 uint), ;; Equipment categories
    service-rating: uint, ;; 1-100
    response-time-sla: uint, ;; Hours
    active-contracts: (list 50 uint),
    total-services-completed: uint,
    average-completion-time: uint,
    customer-satisfaction-score: uint,
    geographic-coverage: (list 20 (string-ascii 50)),
    is-certified: bool
  }
)

;; Maintenance contracts
(define-map maintenance-contracts
  { contract-id: uint }
  {
    equipment-id: uint,
    vendor-id: uint,
    contract-type: uint,
    start-date: uint,
    end-date: uint,
    service-frequency: uint, ;; Days between services
    monthly-cost: uint,
    response-time-sla: uint,
    uptime-guarantee: uint, ;; Percentage
    coverage-scope: (list 20 (string-ascii 50)),
    performance-penalties: uint,
    auto-renewal: bool,
    next-service-due: uint,
    total-services-completed: uint
  }
)

;; Equipment service history
(define-map service-records
  { service-id: uint }
  {
    equipment-id: uint,
    contract-id: uint,
    vendor-id: uint,
    service-type: uint, ;; 1: preventive, 2: corrective, 3: emergency
    scheduled-date: uint,
    actual-start: uint,
    completion-date: uint,
    service-status: uint,
    technician-id: (string-ascii 50),
    parts-replaced: (list 10 (string-ascii 50)),
    labor-hours: uint,
    total-cost: uint,
    service-notes: (string-ascii 500),
    quality-rating: uint ;; 1-100
  }
)

;; Equipment maintenance schedules
(define-map maintenance-schedules
  { equipment-id: uint }
  {
    last-preventive-service: uint,
    next-preventive-due: uint,
    service-interval: uint, ;; Days
    maintenance-window: uint, ;; Hours
    priority-level: uint,
    criticality-rating: uint,
    downtime-cost-per-hour: uint,
    scheduled-services: (list 20 uint),
    maintenance-budget: uint,
    year-to-date-costs: uint
  }
)

;; Service Level Agreements (SLAs)
(define-map service-slas
  { sla-id: uint }
  {
    contract-id: uint,
    response-time-target: uint,
    resolution-time-target: uint,
    uptime-guarantee: uint,
    availability-target: uint,
    performance-metrics: (list 10 uint),
    penalty-structure: (list 5 uint),
    bonus-structure: (list 5 uint),
    reporting-frequency: uint,
    escalation-procedures: (string-ascii 300)
  }
)

;; Vendor performance tracking
(define-map vendor-performance
  { vendor-id: uint, period: uint }
  {
    services-completed: uint,
    average-response-time: uint,
    average-resolution-time: uint,
    sla-compliance-rate: uint,
    customer-satisfaction: uint,
    cost-efficiency-score: uint,
    equipment-uptime-achieved: uint,
    repeat-service-rate: uint, ;; Lower is better
    on-time-completion-rate: uint
  }
)

;; Maintenance cost analytics
(define-map cost-analytics
  { equipment-id: uint, period: uint }
  {
    total-maintenance-cost: uint,
    preventive-cost: uint,
    corrective-cost: uint,
    emergency-cost: uint,
    parts-cost: uint,
    labor-cost: uint,
    downtime-cost: uint,
    cost-per-hour-utilization: uint,
    budget-variance: int
  }
)

;; Compliance tracking
(define-map compliance-records
  { record-id: uint }
  {
    equipment-id: uint,
    regulation-type: (string-ascii 50),
    compliance-date: uint,
    expiration-date: uint,
    certification-body: (string-ascii 100),
    compliance-status: uint, ;; 1: compliant, 2: pending, 3: non-compliant
    required-actions: (list 10 (string-ascii 100)),
    documentation-reference: (string-ascii 100),
    next-audit-date: uint
  }
)

;; Parts inventory management
(define-map parts-inventory
  { part-id: uint }
  {
    part-number: (string-ascii 50),
    description: (string-ascii 200),
    compatible-equipment: (list 20 uint),
    stock-level: uint,
    reorder-point: uint,
    unit-cost: uint,
    supplier-info: (string-ascii 200),
    lead-time-days: uint,
    criticality-level: uint,
    shelf-life-months: uint
  }
)

;; Global system variables
(define-data-var next-vendor-id uint u1)
(define-data-var next-contract-id uint u1)
(define-data-var next-service-id uint u1)
(define-data-var next-sla-id uint u1)
(define-data-var next-record-id uint u1)
(define-data-var next-part-id uint u1)
(define-data-var emergency-response-threshold uint u4) ;; 4 hours
(define-data-var minimum-vendor-rating uint u75) ;; 75/100
(define-data-var system-maintenance-active bool true)

;; Private Functions

;; Calculate service priority based on equipment criticality and issue severity
(define-private (calculate-service-priority (equipment-criticality uint) (issue-severity uint))
  (if (is-eq equipment-criticality CRITICAL_LIFE_SUPPORT)
    PRIORITY_CRITICAL
    (if (is-eq issue-severity u3)
      PRIORITY_EMERGENCY
      (if (is-eq issue-severity u2)
        PRIORITY_URGENT
        PRIORITY_ROUTINE
      )
    )
  )
)

;; Calculate maintenance cost per utilization hour
(define-private (calculate-cost-per-hour (total-cost uint) (utilization-hours uint))
  (if (is-eq utilization-hours u0)
    u0
    (/ total-cost utilization-hours)
  )
)

;; Validate vendor certification for equipment type
(define-private (validate-vendor-certification (vendor-id uint) (equipment-category uint))
  (match (map-get? service-vendors { vendor-id: vendor-id })
    vendor
    (and
      (get is-certified vendor)
      (>= (get service-rating vendor) (var-get minimum-vendor-rating))
      (is-some (index-of? (get specializations vendor) equipment-category))
    )
    false
  )
)

;; Calculate SLA compliance score
(define-private (calculate-sla-compliance (response-time uint) (target-time uint) (resolution-time uint) (target-resolution uint))
  (let (
    (response-score (if (<= response-time target-time) u100 u0))
    (resolution-score (if (<= resolution-time target-resolution) u100 u0))
  )
    (/ (+ response-score resolution-score) u2)
  )
)

;; Check if maintenance is overdue
(define-private (check-maintenance-overdue (equipment-id uint) (current-date uint))
  (match (map-get? maintenance-schedules { equipment-id: equipment-id })
    schedule
    (> current-date (get next-preventive-due schedule))
    false
  )
)

;; Calculate downtime cost impact
(define-private (calculate-downtime-cost (downtime-hours uint) (hourly-cost uint))
  (* downtime-hours hourly-cost)
)

;; Public Functions

;; Register service vendor
(define-public (register-service-vendor
    (name (string-ascii 100))
    (contact-info (string-ascii 200))
    (certification-type uint)
    (specializations (list 10 uint))
    (response-time-sla uint)
    (geographic-coverage (list 20 (string-ascii 50)))
  )
  (let (
    (vendor-id (var-get next-vendor-id))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= certification-type u4) ERR_INVALID_VENDOR)
    (asserts! (> response-time-sla u0) ERR_INVALID_SLA)
    
    (map-set service-vendors
      { vendor-id: vendor-id }
      {
        name: name,
        contact-info: contact-info,
        certification-type: certification-type,
        specializations: specializations,
        service-rating: u80, ;; Default rating
        response-time-sla: response-time-sla,
        active-contracts: (list),
        total-services-completed: u0,
        average-completion-time: u0,
        customer-satisfaction-score: u80,
        geographic-coverage: geographic-coverage,
        is-certified: true
      }
    )
    
    (var-set next-vendor-id (+ vendor-id u1))
    (ok vendor-id)
  )
)

;; Create maintenance contract
(define-public (create-maintenance-contract
    (equipment-id uint)
    (vendor-id uint)
    (contract-type uint)
    (contract-duration-months uint)
    (service-frequency-days uint)
    (monthly-cost uint)
    (response-time-sla uint)
    (uptime-guarantee uint)
    (coverage-scope (list 20 (string-ascii 50)))
  )
  (let (
    (contract-id (var-get next-contract-id))
    (start-date stacks-block-height)
    (end-date (+ start-date (* contract-duration-months u4320))) ;; Approximate blocks per month
    (vendor-data (unwrap! (map-get? service-vendors { vendor-id: vendor-id }) ERR_INVALID_VENDOR))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= contract-type u4) ERR_INVALID_CONTRACT)
    (asserts! (> contract-duration-months u0) ERR_INVALID_CONTRACT)
    (asserts! (<= uptime-guarantee u100) ERR_INVALID_SLA)
    (asserts! (validate-vendor-certification vendor-id u1) ERR_INSUFFICIENT_RATING) ;; Simplified equipment category
    
    ;; Create maintenance contract
    (map-set maintenance-contracts
      { contract-id: contract-id }
      {
        equipment-id: equipment-id,
        vendor-id: vendor-id,
        contract-type: contract-type,
        start-date: start-date,
        end-date: end-date,
        service-frequency: service-frequency-days,
        monthly-cost: monthly-cost,
        response-time-sla: response-time-sla,
        uptime-guarantee: uptime-guarantee,
        coverage-scope: coverage-scope,
        performance-penalties: (/ monthly-cost u10), ;; 10% penalty
        auto-renewal: false,
        next-service-due: (+ start-date service-frequency-days),
        total-services-completed: u0
      }
    )
    
    ;; Update vendor's active contracts
    (map-set service-vendors
      { vendor-id: vendor-id }
      (merge vendor-data 
        {
          active-contracts: (unwrap-panic (as-max-len? (append (get active-contracts vendor-data) contract-id) u50))
        }
      )
    )
    
    (var-set next-contract-id (+ contract-id u1))
    (ok contract-id)
  )
)

;; Schedule maintenance service
(define-public (schedule-maintenance-service
    (equipment-id uint)
    (contract-id uint)
    (service-type uint)
    (scheduled-date uint)
    (priority-level uint)
  )
  (let (
    (service-id (var-get next-service-id))
    (contract-data (unwrap! (map-get? maintenance-contracts { contract-id: contract-id }) ERR_INVALID_CONTRACT))
    (vendor-id (get vendor-id contract-data))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq equipment-id (get equipment-id contract-data)) ERR_INVALID_EQUIPMENT)
    (asserts! (<= service-type u3) ERR_INVALID_CONTRACT)
    (asserts! (<= priority-level u4) ERR_INVALID_CONTRACT)
    (asserts! (> scheduled-date stacks-block-height) ERR_INVALID_CONTRACT)
    
    ;; Create service record
    (map-set service-records
      { service-id: service-id }
      {
        equipment-id: equipment-id,
        contract-id: contract-id,
        vendor-id: vendor-id,
        service-type: service-type,
        scheduled-date: scheduled-date,
        actual-start: u0,
        completion-date: u0,
        service-status: STATUS_SCHEDULED,
        technician-id: "",
        parts-replaced: (list),
        labor-hours: u0,
        total-cost: u0,
        service-notes: "",
        quality-rating: u0
      }
    )
    
    ;; Update maintenance schedule if preventive service
    (if (is-eq service-type u1)
      (begin
        (map-set maintenance-schedules
          { equipment-id: equipment-id }
          {
            last-preventive-service: stacks-block-height,
            next-preventive-due: (+ scheduled-date (get service-frequency contract-data)),
            service-interval: (get service-frequency contract-data),
            maintenance-window: u4, ;; 4 hours default
            priority-level: priority-level,
            criticality-rating: u2, ;; Default medium
            downtime-cost-per-hour: u100, ;; Default cost
            scheduled-services: (unwrap-panic (as-max-len? (list service-id) u20)),
            maintenance-budget: u10000, ;; Default budget
            year-to-date-costs: u0
          }
        )
        true
      )
      true
    )
    
    (var-set next-service-id (+ service-id u1))
    (ok service-id)
  )
)

;; Record service completion
(define-public (complete-maintenance-service
    (service-id uint)
    (actual-completion-date uint)
    (technician-id (string-ascii 50))
    (parts-replaced (list 10 (string-ascii 50)))
    (labor-hours uint)
    (total-cost uint)
    (service-notes (string-ascii 500))
    (quality-rating uint)
  )
  (let (
    (service-data (unwrap! (map-get? service-records { service-id: service-id }) ERR_SERVICE_INCOMPLETE))
    (contract-data (unwrap! (map-get? maintenance-contracts { contract-id: (get contract-id service-data) }) ERR_INVALID_CONTRACT))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get service-status service-data) STATUS_IN_PROGRESS) ERR_SERVICE_INCOMPLETE)
    (asserts! (<= quality-rating u100) ERR_INVALID_CONTRACT)
    (asserts! (> actual-completion-date (get actual-start service-data)) ERR_INVALID_CONTRACT)
    
    ;; Update service record
    (map-set service-records
      { service-id: service-id }
      (merge service-data
        {
          completion-date: actual-completion-date,
          service-status: STATUS_COMPLETED,
          technician-id: technician-id,
          parts-replaced: parts-replaced,
          labor-hours: labor-hours,
          total-cost: total-cost,
          service-notes: service-notes,
          quality-rating: quality-rating
        }
      )
    )
    
    ;; Update contract service count
    (map-set maintenance-contracts
      { contract-id: (get contract-id service-data) }
      (merge contract-data
        {
          total-services-completed: (+ (get total-services-completed contract-data) u1)
        }
      )
    )
    
    (ok true)
  )
)

;; Update vendor performance metrics
(define-public (update-vendor-performance
    (vendor-id uint)
    (period uint)
    (services-completed uint)
    (average-response-time uint)
    (sla-compliance-rate uint)
    (customer-satisfaction uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? service-vendors { vendor-id: vendor-id })) ERR_INVALID_VENDOR)
    (asserts! (<= sla-compliance-rate u100) ERR_INVALID_SLA)
    (asserts! (<= customer-satisfaction u100) ERR_INVALID_VENDOR)
    
    (map-set vendor-performance
      { vendor-id: vendor-id, period: period }
      {
        services-completed: services-completed,
        average-response-time: average-response-time,
        average-resolution-time: u0, ;; To be calculated
        sla-compliance-rate: sla-compliance-rate,
        customer-satisfaction: customer-satisfaction,
        cost-efficiency-score: u80, ;; Placeholder
        equipment-uptime-achieved: u95, ;; Placeholder
        repeat-service-rate: u5, ;; 5% repeat rate
        on-time-completion-rate: u90 ;; 90% on-time
      }
    )
    (ok true)
  )
)

;; Record compliance status
(define-public (record-compliance-status
    (equipment-id uint)
    (regulation-type (string-ascii 50))
    (compliance-date uint)
    (expiration-date uint)
    (certification-body (string-ascii 100))
    (compliance-status uint)
    (required-actions (list 10 (string-ascii 100)))
  )
  (let (
    (record-id (var-get next-record-id))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= compliance-status u3) ERR_INVALID_CONTRACT)
    (asserts! (> expiration-date compliance-date) ERR_INVALID_CONTRACT)
    
    (map-set compliance-records
      { record-id: record-id }
      {
        equipment-id: equipment-id,
        regulation-type: regulation-type,
        compliance-date: compliance-date,
        expiration-date: expiration-date,
        certification-body: certification-body,
        compliance-status: compliance-status,
        required-actions: required-actions,
        documentation-reference: "",
        next-audit-date: (+ expiration-date (* u365 u144)) ;; One year from expiration
      }
    )
    
    (var-set next-record-id (+ record-id u1))
    (ok record-id)
  )
)

;; Calculate maintenance ROI
(define-public (calculate-maintenance-roi
    (equipment-id uint)
    (period uint)
    (revenue-generated uint)
  )
  (let (
    (cost-data (map-get? cost-analytics { equipment-id: equipment-id, period: period }))
    (total-cost (match cost-data
                  data (get total-maintenance-cost data)
                  u1000)) ;; Default cost if no data
    (roi-percentage (if (> total-cost u0)
                      (/ (* (- revenue-generated total-cost) u100) total-cost)
                      u0))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    ;; Update cost analytics with ROI calculation
    (map-set cost-analytics
      { equipment-id: equipment-id, period: period }
      {
        total-maintenance-cost: total-cost,
        preventive-cost: (/ total-cost u2), ;; Estimated 50% preventive
        corrective-cost: (/ total-cost u3), ;; Estimated 33% corrective
        emergency-cost: (/ total-cost u6), ;; Estimated 17% emergency
        parts-cost: (/ total-cost u3),
        labor-cost: (* total-cost u2 (/ u1 u3)),
        downtime-cost: u0,
        cost-per-hour-utilization: (calculate-cost-per-hour total-cost u1000),
        budget-variance: (to-int (- revenue-generated total-cost))
      }
    )
    
    (ok roi-percentage)
  )
)

;; Start service execution
(define-public (start-service
    (service-id uint)
    (technician-id (string-ascii 50))
  )
  (let (
    (service-data (unwrap! (map-get? service-records { service-id: service-id }) ERR_SERVICE_INCOMPLETE))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get service-status service-data) STATUS_SCHEDULED) ERR_SERVICE_INCOMPLETE)
    
    (map-set service-records
      { service-id: service-id }
      (merge service-data
        {
          actual-start: stacks-block-height,
          service-status: STATUS_IN_PROGRESS,
          technician-id: technician-id
        }
      )
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-vendor-info (vendor-id uint))
  (map-get? service-vendors { vendor-id: vendor-id })
)

(define-read-only (get-maintenance-contract (contract-id uint))
  (map-get? maintenance-contracts { contract-id: contract-id })
)

(define-read-only (get-service-record (service-id uint))
  (map-get? service-records { service-id: service-id })
)

(define-read-only (get-maintenance-schedule (equipment-id uint))
  (map-get? maintenance-schedules { equipment-id: equipment-id })
)

(define-read-only (get-vendor-performance (vendor-id uint) (period uint))
  (map-get? vendor-performance { vendor-id: vendor-id, period: period })
)

(define-read-only (get-cost-analytics (equipment-id uint) (period uint))
  (map-get? cost-analytics { equipment-id: equipment-id, period: period })
)

(define-read-only (get-compliance-record (record-id uint))
  (map-get? compliance-records { record-id: record-id })
)

(define-read-only (get-system-settings)
  {
    next-vendor-id: (var-get next-vendor-id),
    next-contract-id: (var-get next-contract-id),
    next-service-id: (var-get next-service-id),
    emergency-response-threshold: (var-get emergency-response-threshold),
    minimum-vendor-rating: (var-get minimum-vendor-rating),
    system-maintenance-active: (var-get system-maintenance-active)
  }
)
