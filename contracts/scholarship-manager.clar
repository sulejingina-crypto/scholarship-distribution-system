;; Scholarship Distribution System
;; A smart contract for managing scholarship funds based on student attendance and academic performance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-parameters (err u105))
(define-constant err-already-disbursed (err u106))
(define-constant err-not-eligible (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-invalid-grade (err u109))
(define-constant err-invalid-attendance (err u110))

;; Minimum thresholds (stored as percentages * 100 for precision)
(define-constant min-attendance-threshold u7500) ;; 75.00%
(define-constant min-gpa-threshold u250) ;; 2.50 GPA (out of 4.0, stored as * 100)
(define-constant max-gpa u400) ;; 4.00 GPA
(define-constant percentage-multiplier u10000) ;; For percentage calculations

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-scholarships-created uint u0)
(define-data-var total-students-registered uint u0)
(define-data-var total-funds-disbursed uint u0)

;; Data Maps

;; Student registry
(define-map students
  { student-id: uint }
  {
    wallet: principal,
    student-name: (string-ascii 100),
    enrollment-date: uint,
    is-active: bool,
    total-attendance-days: uint,
    present-days: uint,
    total-grade-points: uint,
    total-credits: uint,
    scholarship-received: uint
  }
)

;; Student address lookup
(define-map student-addresses
  { wallet: principal }
  { student-id: uint }
)

;; Attendance records
(define-map attendance-records
  { student-id: uint, record-id: uint }
  {
    date: uint,
    present: bool,
    excused: bool,
    recorded-by: principal
  }
)

;; Grade records
(define-map grade-records
  { student-id: uint, grade-id: uint }
  {
    assessment-name: (string-ascii 50),
    grade-value: uint,
    max-points: uint,
    credit-weight: uint,
    submission-date: uint,
    recorded-by: principal
  }
)

;; Scholarship pools
(define-map scholarship-pools
  { pool-id: uint }
  {
    pool-name: (string-ascii 100),
    total-amount: uint,
    distributed-amount: uint,
    amount-per-student: uint,
    min-attendance: uint,
    min-gpa: uint,
    created-by: principal,
    is-active: bool,
    disbursement-period: uint
  }
)

;; Disbursement tracking
(define-map disbursements
  { student-id: uint, pool-id: uint }
  {
    amount: uint,
    disbursed: bool,
    disbursement-date: uint,
    attendance-rate: uint,
    gpa: uint
  }
)

;; Administrator roles
(define-map administrators
  { admin-address: principal }
  { role: (string-ascii 20), authorized: bool }
)

;; Instructors
(define-map instructors
  { instructor-address: principal }
  { authorized: bool, assigned-date: uint }
)

;; Counters for IDs
(define-map student-attendance-counter
  { student-id: uint }
  { count: uint }
)

(define-map student-grade-counter
  { student-id: uint }
  { count: uint }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-administrator (address principal))
  (default-to false 
    (get authorized (map-get? administrators { admin-address: address }))
  )
)

(define-private (is-instructor (address principal))
  (default-to false
    (get authorized (map-get? instructors { instructor-address: address }))
  )
)

(define-private (calculate-percentage (numerator uint) (denominator uint))
  (if (is-eq denominator u0)
    u0
    (/ (* numerator percentage-multiplier) denominator)
  )
)

;; Public Functions

;; Administrative Functions

(define-public (add-administrator (admin principal) (role (string-ascii 20)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set administrators
      { admin-address: admin }
      { role: role, authorized: true }
    ))
  )
)

(define-public (add-instructor (instructor principal))
  (begin
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (ok (map-set instructors
      { instructor-address: instructor }
      { authorized: true, assigned-date: stacks-block-height }
    ))
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (var-set contract-paused (not (var-get contract-paused))))
  )
)

;; Student Management

(define-public (register-student (student-wallet principal) (name (string-ascii 100)))
  (let
    (
      (new-student-id (+ (var-get total-students-registered) u1))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (or (is-contract-owner) (is-administrator tx-sender) (is-instructor tx-sender)) err-unauthorized)
    (asserts! (is-none (map-get? student-addresses { wallet: student-wallet })) err-already-exists)
    
    (map-set students
      { student-id: new-student-id }
      {
        wallet: student-wallet,
        student-name: name,
        enrollment-date: stacks-block-height,
        is-active: true,
        total-attendance-days: u0,
        present-days: u0,
        total-grade-points: u0,
        total-credits: u0,
        scholarship-received: u0
      }
    )
    
    (map-set student-addresses
      { wallet: student-wallet }
      { student-id: new-student-id }
    )
    
    (map-set student-attendance-counter
      { student-id: new-student-id }
      { count: u0 }
    )
    
    (map-set student-grade-counter
      { student-id: new-student-id }
      { count: u0 }
    )
    
    (var-set total-students-registered new-student-id)
    (ok new-student-id)
  )
)

(define-public (deactivate-student (student-id uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
    )
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (ok (map-set students
      { student-id: student-id }
      (merge student { is-active: false })
    ))
  )
)

;; Attendance Management

(define-public (record-attendance (student-id uint) (present bool) (excused bool))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
      (counter (default-to { count: u0 } (map-get? student-attendance-counter { student-id: student-id })))
      (new-count (+ (get count counter) u1))
      (new-total-days (+ (get total-attendance-days student) u1))
      (new-present-days (if present (+ (get present-days student) u1) (get present-days student)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (or (is-instructor tx-sender) (is-administrator tx-sender) (is-contract-owner)) err-unauthorized)
    (asserts! (get is-active student) err-not-found)
    
    (map-set attendance-records
      { student-id: student-id, record-id: new-count }
      {
        date: stacks-block-height,
        present: present,
        excused: excused,
        recorded-by: tx-sender
      }
    )
    
    (map-set student-attendance-counter
      { student-id: student-id }
      { count: new-count }
    )
    
    (ok (map-set students
      { student-id: student-id }
      (merge student {
        total-attendance-days: new-total-days,
        present-days: new-present-days
      })
    ))
  )
)

;; Grade Management

(define-public (submit-grade 
  (student-id uint) 
  (assessment (string-ascii 50)) 
  (grade uint) 
  (max-points uint)
  (credits uint)
  )
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
      (counter (default-to { count: u0 } (map-get? student-grade-counter { student-id: student-id })))
      (new-count (+ (get count counter) u1))
      (grade-points (/ (* grade max-gpa) max-points))
      (weighted-points (* grade-points credits))
      (new-total-points (+ (get total-grade-points student) weighted-points))
      (new-total-credits (+ (get total-credits student) credits))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (or (is-instructor tx-sender) (is-administrator tx-sender) (is-contract-owner)) err-unauthorized)
    (asserts! (get is-active student) err-not-found)
    (asserts! (<= grade max-points) err-invalid-grade)
    (asserts! (> max-points u0) err-invalid-parameters)
    
    (map-set grade-records
      { student-id: student-id, grade-id: new-count }
      {
        assessment-name: assessment,
        grade-value: grade,
        max-points: max-points,
        credit-weight: credits,
        submission-date: stacks-block-height,
        recorded-by: tx-sender
      }
    )
    
    (map-set student-grade-counter
      { student-id: student-id }
      { count: new-count }
    )
    
    (ok (map-set students
      { student-id: student-id }
      (merge student {
        total-grade-points: new-total-points,
        total-credits: new-total-credits
      })
    ))
  )
)

;; Scholarship Pool Management

(define-public (create-scholarship-pool
  (name (string-ascii 100))
  (total-amount uint)
  (amount-per-student uint)
  (attendance-requirement uint)
  (gpa-requirement uint)
  (period uint)
  )
  (let
    (
      (new-pool-id (+ (var-get total-scholarships-created) u1))
    )
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (asserts! (> total-amount u0) err-invalid-parameters)
    (asserts! (> amount-per-student u0) err-invalid-parameters)
    (asserts! (<= attendance-requirement percentage-multiplier) err-invalid-parameters)
    (asserts! (<= gpa-requirement max-gpa) err-invalid-parameters)
    
    (map-set scholarship-pools
      { pool-id: new-pool-id }
      {
        pool-name: name,
        total-amount: total-amount,
        distributed-amount: u0,
        amount-per-student: amount-per-student,
        min-attendance: attendance-requirement,
        min-gpa: gpa-requirement,
        created-by: tx-sender,
        is-active: true,
        disbursement-period: period
      }
    )
    
    (var-set total-scholarships-created new-pool-id)
    (ok new-pool-id)
  )
)

(define-public (deactivate-scholarship-pool (pool-id uint))
  (let
    (
      (pool (unwrap! (map-get? scholarship-pools { pool-id: pool-id }) err-not-found))
    )
    (asserts! (or (is-contract-owner) (is-eq tx-sender (get created-by pool))) err-unauthorized)
    (ok (map-set scholarship-pools
      { pool-id: pool-id }
      (merge pool { is-active: false })
    ))
  )
)

;; Disbursement Functions

(define-public (disburse-scholarship (student-id uint) (pool-id uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
      (pool (unwrap! (map-get? scholarship-pools { pool-id: pool-id }) err-not-found))
      (attendance-rate (calculate-percentage (get present-days student) (get total-attendance-days student)))
      (gpa (if (> (get total-credits student) u0)
             (/ (get total-grade-points student) (get total-credits student))
             u0))
      (existing-disbursement (map-get? disbursements { student-id: student-id, pool-id: pool-id }))
      (amount (get amount-per-student pool))
      (new-distributed (+ (get distributed-amount pool) amount))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (or (is-contract-owner) (is-administrator tx-sender)) err-unauthorized)
    (asserts! (get is-active student) err-not-found)
    (asserts! (get is-active pool) err-not-found)
    (asserts! (is-none existing-disbursement) err-already-disbursed)
    (asserts! (>= attendance-rate (get min-attendance pool)) err-not-eligible)
    (asserts! (>= gpa (get min-gpa pool)) err-not-eligible)
    (asserts! (<= new-distributed (get total-amount pool)) err-insufficient-funds)
    
    (map-set disbursements
      { student-id: student-id, pool-id: pool-id }
      {
        amount: amount,
        disbursed: true,
        disbursement-date: stacks-block-height,
        attendance-rate: attendance-rate,
        gpa: gpa
      }
    )
    
    (map-set scholarship-pools
      { pool-id: pool-id }
      (merge pool { distributed-amount: new-distributed })
    )
    
    (map-set students
      { student-id: student-id }
      (merge student { scholarship-received: (+ (get scholarship-received student) amount) })
    )
    
    (var-set total-funds-disbursed (+ (var-get total-funds-disbursed) amount))
    (ok amount)
  )
)

;; Read-Only Functions

(define-read-only (get-student-info (student-id uint))
  (ok (unwrap! (map-get? students { student-id: student-id }) err-not-found))
)

(define-read-only (get-student-by-wallet (wallet principal))
  (let
    (
      (student-lookup (unwrap! (map-get? student-addresses { wallet: wallet }) err-not-found))
    )
    (ok (unwrap! (map-get? students { student-id: (get student-id student-lookup) }) err-not-found))
  )
)

(define-read-only (get-attendance-rate (student-id uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
    )
    (ok (calculate-percentage (get present-days student) (get total-attendance-days student)))
  )
)

(define-read-only (get-gpa (student-id uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
    )
    (ok (if (> (get total-credits student) u0)
          (/ (get total-grade-points student) (get total-credits student))
          u0))
  )
)

(define-read-only (check-eligibility (student-id uint) (pool-id uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-not-found))
      (pool (unwrap! (map-get? scholarship-pools { pool-id: pool-id }) err-not-found))
      (attendance-rate (calculate-percentage (get present-days student) (get total-attendance-days student)))
      (gpa (if (> (get total-credits student) u0)
             (/ (get total-grade-points student) (get total-credits student))
             u0))
    )
    (ok {
      eligible: (and 
        (>= attendance-rate (get min-attendance pool))
        (>= gpa (get min-gpa pool))
        (get is-active student)
        (get is-active pool)
      ),
      attendance-rate: attendance-rate,
      gpa: gpa,
      min-attendance-required: (get min-attendance pool),
      min-gpa-required: (get min-gpa pool)
    })
  )
)

(define-read-only (get-scholarship-pool (pool-id uint))
  (ok (unwrap! (map-get? scholarship-pools { pool-id: pool-id }) err-not-found))
)

(define-read-only (get-disbursement-info (student-id uint) (pool-id uint))
  (ok (map-get? disbursements { student-id: student-id, pool-id: pool-id }))
)

(define-read-only (get-attendance-record (student-id uint) (record-id uint))
  (ok (map-get? attendance-records { student-id: student-id, record-id: record-id }))
)

(define-read-only (get-grade-record (student-id uint) (grade-id uint))
  (ok (map-get? grade-records { student-id: student-id, grade-id: grade-id }))
)

(define-read-only (get-total-students)
  (ok (var-get total-students-registered))
)

(define-read-only (get-total-scholarships)
  (ok (var-get total-scholarships-created))
)

(define-read-only (get-total-disbursed)
  (ok (var-get total-funds-disbursed))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-remaining-pool-balance (pool-id uint))
  (let
    (
      (pool (unwrap! (map-get? scholarship-pools { pool-id: pool-id }) err-not-found))
    )
    (ok (- (get total-amount pool) (get distributed-amount pool)))
  )
)

(define-read-only (get-student-attendance-count (student-id uint))
  (ok (default-to { count: u0 } (map-get? student-attendance-counter { student-id: student-id })))
)

(define-read-only (get-student-grade-count (student-id uint))
  (ok (default-to { count: u0 } (map-get? student-grade-counter { student-id: student-id })))
)

;; title: scholarship-manager
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

