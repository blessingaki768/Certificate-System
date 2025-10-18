;; Educational Credential Management System Smart Contract
;; A decentralized platform for managing academic institutions, courses, student enrollments, and verifiable certificates
;; Enables transparent and tamper-proof tracking of educational achievements across multiple institutions

;; Error codes for unauthorized operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u101))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u115))

;; Error codes for entity lookups
(define-constant ERR-INSTITUTION-NOT-FOUND (err u102))
(define-constant ERR-COURSE-NOT-FOUND (err u103))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u107))
(define-constant ERR-STUDENT-NOT-ENROLLED (err u109))

;; Error codes for duplicate prevention
(define-constant ERR-COURSE-ALREADY-EXISTS (err u104))
(define-constant ERR-CERTIFICATE-ALREADY-EXISTS (err u108))

;; Error codes for validation failures
(define-constant ERR-INVALID-DURATION (err u105))
(define-constant ERR-INVALID-CREDITS (err u106))
(define-constant ERR-INVALID-GRADE (err u111))
(define-constant ERR-INVALID-INPUT-LENGTH (err u113))
(define-constant ERR-INVALID-PRINCIPAL (err u116))
(define-constant ERR-INVALID-ID (err u117))
(define-constant ERR-INVALID-HASH (err u118))

;; Error codes for approval status
(define-constant ERR-COURSE-NOT-APPROVED (err u110))
(define-constant ERR-INSTITUTION-NOT-APPROVED (err u112))
(define-constant ERR-CERTIFICATE-EXPIRED (err u114))

;; Validation boundaries for course duration (in weeks)
(define-constant min-course-duration u1)
(define-constant max-course-duration u52)

;; Validation boundaries for course credits
(define-constant min-credits u1)
(define-constant max-credits u10)

;; Validation boundaries for student grades (0-100 scale)
(define-constant min-grade u0)
(define-constant max-grade u100)

;; String length limits for text fields
(define-constant max-string-length u256)
(define-constant max-description-length u512)

;; Certificate validity period in weeks (10 years)
(define-constant certificate-validity-weeks u520)

;; Hash length for certificate verification
(define-constant hash-length u32)

;; Contract deployer address with administrative privileges
(define-constant contract-owner tx-sender)

;; Storage for educational institution records
(define-map institution-registry
  { institution-id: uint }
  {
    name: (string-ascii 256),
    address: principal,
    approved: bool,
    accreditation-level: uint,
    created-at: uint
  }
)

;; Storage for academic course information
(define-map course-catalog
  { course-id: uint }
  {
    title: (string-ascii 256),
    institution-id: uint,
    description: (string-ascii 512),
    duration-weeks: uint,
    credits: uint,
    approved: bool,
    created-at: uint,
    instructor: principal
  }
)

;; Storage for student course enrollment records
(define-map student-enrollments
  { student: principal, course-id: uint }
  {
    enrolled-at: uint,
    completed: bool,
    grade: (optional uint),
    completion-date: (optional uint)
  }
)

;; Storage for issued academic certificates
(define-map certificate-registry
  { certificate-id: uint }
  {
    student: principal,
    course-id: uint,
    institution-id: uint,
    issue-date: uint,
    expiry-date: uint,
    grade: uint,
    certificate-hash: (buff 32),
    verified: bool
  }
)

;; Auto-incrementing counter for institution IDs
(define-data-var next-institution-id uint u0)

;; Auto-incrementing counter for course IDs
(define-data-var next-course-id uint u0)

;; Auto-incrementing counter for certificate IDs
(define-data-var next-certificate-id uint u0)

;; Quick lookup for approved institution addresses
(define-map institution-approval-status principal bool)

;; Storage for course prerequisite requirements
(define-map course-prerequisites
  { course-id: uint }
  { prerequisite-courses: (list 10 uint) }
)

;; Validates that a string is non-empty and within maximum length
(define-private (is-valid-string-length (input-string (string-ascii 256)))
  (and (> (len input-string) u0) (<= (len input-string) max-string-length))
)

;; Validates that a description is non-empty and within maximum length
(define-private (is-valid-description-length (input-description (string-ascii 512)))
  (and (> (len input-description) u0) (<= (len input-description) max-description-length))
)

;; Validates that course duration falls within acceptable range
(define-private (is-valid-duration (weeks uint))
  (and (>= weeks min-course-duration) (<= weeks max-course-duration))
)

;; Validates that course credits fall within acceptable range
(define-private (is-valid-credits (credit-value uint))
  (and (>= credit-value min-credits) (<= credit-value max-credits))
)

;; Validates that a grade is within 0-100 range
(define-private (is-valid-grade (grade-value uint))
  (and (>= grade-value min-grade) (<= grade-value max-grade))
)

;; Validates that a principal address is not the burn address
(define-private (is-valid-principal (wallet-address principal))
  (not (is-eq wallet-address 'SP000000000000000000002Q6VF78))
)

;; Validates that an ID is greater than zero
(define-private (is-valid-id (identifier uint))
  (> identifier u0)
)

;; Validates that a hash buffer has the correct length
(define-private (is-valid-hash (hash-buffer (buff 32)))
  (is-eq (len hash-buffer) hash-length)
)

;; Validates that an accreditation level is between 1 and 5
(define-private (is-valid-accreditation-level (level uint))
  (and (> level u0) (<= level u5))
)

;; Registers a new educational institution in the system
;; Only the contract owner can register institutions
;; Returns the new institution ID upon success
(define-public (register-institution (institution-name (string-ascii 256)) (institution-address principal))
  (let ((new-institution-id (+ (var-get next-institution-id) u1)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-string-length institution-name) ERR-INVALID-INPUT-LENGTH)
    (asserts! (is-valid-principal institution-address) ERR-INVALID-PRINCIPAL)
    (map-set institution-registry
      { institution-id: new-institution-id }
      {
        name: institution-name,
        address: institution-address,
        approved: false,
        accreditation-level: u1,
        created-at: block-height
      }
    )
    (var-set next-institution-id new-institution-id)
    (ok new-institution-id)
  )
)

;; Approves an institution for course accreditation with a specific level
;; Only the contract owner can approve institutions
;; Updates both the institution registry and approval status map
(define-public (approve-institution (institution-id uint) (accreditation-level uint))
  (let ((institution-data (unwrap! (map-get? institution-registry { institution-id: institution-id }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id institution-id) ERR-INVALID-ID)
    (asserts! (is-valid-accreditation-level accreditation-level) ERR-INVALID-INPUT-LENGTH)
    (map-set institution-registry
      { institution-id: institution-id }
      (merge institution-data { approved: true, accreditation-level: accreditation-level })
    )
    (map-set institution-approval-status (get address institution-data) true)
    (ok true)
  )
)

;; Creates a new course under an approved institution
;; Can be called by the institution address or contract owner
;; Returns the new course ID upon success
(define-public (create-course 
  (course-title (string-ascii 256))
  (institution-id uint)
  (course-description (string-ascii 512))
  (duration-weeks uint)
  (credit-hours uint)
  (course-instructor principal))
  (let ((new-course-id (+ (var-get next-course-id) u1))
        (institution-data (unwrap! (map-get? institution-registry { institution-id: institution-id }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (get approved institution-data) ERR-INSTITUTION-NOT-APPROVED)
    (asserts! (or (is-eq tx-sender (get address institution-data)) (is-eq tx-sender contract-owner)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-string-length course-title) ERR-INVALID-INPUT-LENGTH)
    (asserts! (is-valid-id institution-id) ERR-INVALID-ID)
    (asserts! (is-valid-description-length course-description) ERR-INVALID-INPUT-LENGTH)
    (asserts! (is-valid-duration duration-weeks) ERR-INVALID-DURATION)
    (asserts! (is-valid-credits credit-hours) ERR-INVALID-CREDITS)
    (asserts! (is-valid-principal course-instructor) ERR-INVALID-PRINCIPAL)
    (map-set course-catalog
      { course-id: new-course-id }
      {
        title: course-title,
        institution-id: institution-id,
        description: course-description,
        duration-weeks: duration-weeks,
        credits: credit-hours,
        approved: false,
        created-at: block-height,
        instructor: course-instructor
      }
    )
    (var-set next-course-id new-course-id)
    (ok new-course-id)
  )
)

;; Approves a course for accreditation
;; Can be called by the contract owner or the owning institution
;; Requires the institution to be approved
(define-public (approve-course (course-id uint))
  (let ((course-data (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (institution-data (unwrap! (map-get? institution-registry { institution-id: (get institution-id course-data) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get address institution-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (get approved institution-data) ERR-INSTITUTION-NOT-APPROVED)
    (map-set course-catalog
      { course-id: course-id }
      (merge course-data { approved: true })
    )
    (ok true)
  )
)

;; Enrolls a student in an approved course
;; Can be called by the student, institution, or instructor
;; Prevents duplicate enrollments
(define-public (enroll-student (student-address principal) (course-id uint))
  (let ((course-data (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (institution-data (unwrap! (map-get? institution-registry { institution-id: (get institution-id course-data) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (get approved course-data) ERR-COURSE-NOT-APPROVED)
    (asserts! (is-valid-principal student-address) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (or (is-eq tx-sender student-address) 
                  (is-eq tx-sender (get address institution-data))
                  (is-eq tx-sender (get instructor course-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-none (map-get? student-enrollments { student: student-address, course-id: course-id })) ERR-CERTIFICATE-ALREADY-EXISTS)
    (map-set student-enrollments
      { student: student-address, course-id: course-id }
      {
        enrolled-at: block-height,
        completed: false,
        grade: none,
        completion-date: none
      }
    )
    (ok true)
  )
)

;; Marks a course as completed for a student and assigns a final grade
;; Can only be called by the course instructor or institution
;; Records the completion date and grade
(define-public (complete-course (student-address principal) (course-id uint) (final-grade uint))
  (let ((course-data (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (enrollment-data (unwrap! (map-get? student-enrollments { student: student-address, course-id: course-id }) ERR-STUDENT-NOT-ENROLLED))
        (institution-data (unwrap! (map-get? institution-registry { institution-id: (get institution-id course-data) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get instructor course-data))
                  (is-eq tx-sender (get address institution-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal student-address) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (is-valid-grade final-grade) ERR-INVALID-GRADE)
    (map-set student-enrollments
      { student: student-address, course-id: course-id }
      (merge enrollment-data {
        completed: true,
        grade: (some final-grade),
        completion-date: (some block-height)
      })
    )
    (ok true)
  )
)

;; Issues a verifiable certificate for a completed course
;; Requires the student to have completed the course
;; Can only be called by the institution or instructor
;; Returns the new certificate ID
(define-public (issue-certificate (student-address principal) (course-id uint) (certificate-hash (buff 32)))
  (let ((new-certificate-id (+ (var-get next-certificate-id) u1))
        (course-data (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (enrollment-data (unwrap! (map-get? student-enrollments { student: student-address, course-id: course-id }) ERR-STUDENT-NOT-ENROLLED))
        (institution-data (unwrap! (map-get? institution-registry { institution-id: (get institution-id course-data) }) ERR-INSTITUTION-NOT-FOUND))
        (student-grade (unwrap! (get grade enrollment-data) ERR-INVALID-GRADE)))
    (asserts! (get completed enrollment-data) ERR-STUDENT-NOT-ENROLLED)
    (asserts! (is-valid-principal student-address) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (is-valid-hash certificate-hash) ERR-INVALID-HASH)
    (asserts! (or (is-eq tx-sender (get address institution-data))
                  (is-eq tx-sender (get instructor course-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-none (map-get? certificate-registry { certificate-id: new-certificate-id })) ERR-CERTIFICATE-ALREADY-EXISTS)
    (map-set certificate-registry
      { certificate-id: new-certificate-id }
      {
        student: student-address,
        course-id: course-id,
        institution-id: (get institution-id course-data),
        issue-date: block-height,
        expiry-date: (+ block-height certificate-validity-weeks),
        grade: student-grade,
        certificate-hash: certificate-hash,
        verified: true
      }
    )
    (var-set next-certificate-id new-certificate-id)
    (ok new-certificate-id)
  )
)

;; Verifies the authenticity and validity of a certificate
;; Checks if the certificate exists, is verified, and not expired
;; Returns the certificate data if valid
(define-read-only (verify-certificate (certificate-id uint))
  (let ((certificate-data (unwrap! (map-get? certificate-registry { certificate-id: certificate-id }) ERR-CERTIFICATE-NOT-FOUND)))
    (asserts! (is-valid-id certificate-id) ERR-INVALID-ID)
    (asserts! (get verified certificate-data) ERR-CERTIFICATE-NOT-FOUND)
    (asserts! (> (get expiry-date certificate-data) block-height) ERR-CERTIFICATE-EXPIRED)
    (ok certificate-data)
  )
)

;; Retrieves detailed information about an institution
;; Returns none if the institution doesn't exist
(define-read-only (get-institution (institution-id uint))
  (begin
    (asserts! (is-valid-id institution-id) ERR-INVALID-ID)
    (ok (map-get? institution-registry { institution-id: institution-id }))
  )
)

;; Retrieves detailed information about a course
;; Returns none if the course doesn't exist
(define-read-only (get-course (course-id uint))
  (begin
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (ok (map-get? course-catalog { course-id: course-id }))
  )
)

;; Retrieves enrollment information for a specific student and course
;; Returns none if the enrollment doesn't exist
(define-read-only (get-enrollment (student-address principal) (course-id uint))
  (begin
    (asserts! (is-valid-principal student-address) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (ok (map-get? student-enrollments { student: student-address, course-id: course-id }))
  )
)

;; Retrieves detailed information about a certificate
;; Returns none if the certificate doesn't exist
(define-read-only (get-certificate (certificate-id uint))
  (begin
    (asserts! (is-valid-id certificate-id) ERR-INVALID-ID)
    (ok (map-get? certificate-registry { certificate-id: certificate-id }))
  )
)

;; Checks if an institution address is approved for accreditation
;; Returns false if the institution is not found or not approved
(define-read-only (is-institution-approved (institution-address principal))
  (begin
    (asserts! (is-valid-principal institution-address) ERR-INVALID-PRINCIPAL)
    (ok (default-to false (map-get? institution-approval-status institution-address)))
  )
)

;; Returns the total number of registered institutions
(define-read-only (get-institution-count)
  (ok (var-get next-institution-id))
)

;; Returns the total number of created courses
(define-read-only (get-course-count)
  (ok (var-get next-course-id))
)

;; Returns the total number of issued certificates
(define-read-only (get-certificate-count)
  (ok (var-get next-certificate-id))
)

;; Revokes a certificate, marking it as unverified
;; Can only be called by the contract owner or issuing institution
;; Used for cases of fraud or administrative errors
(define-public (revoke-certificate (certificate-id uint))
  (let ((certificate-data (unwrap! (map-get? certificate-registry { certificate-id: certificate-id }) ERR-CERTIFICATE-NOT-FOUND))
        (institution-data (unwrap! (map-get? institution-registry { institution-id: (get institution-id certificate-data) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (is-valid-id certificate-id) ERR-INVALID-ID)
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-eq tx-sender (get address institution-data))) ERR-UNAUTHORIZED-ACCESS)
    (map-set certificate-registry
      { certificate-id: certificate-id }
      (merge certificate-data { verified: false })
    )
    (ok true)
  )
)

;; Transfers course ownership to a new instructor
;; Can only be called by the current instructor or institution
;; Useful for instructor changes or course reassignments
(define-public (transfer-course (course-id uint) (new-instructor principal))
  (let ((course-data (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (institution-data (unwrap! (map-get? institution-registry { institution-id: (get institution-id course-data) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (is-valid-principal new-instructor) ERR-INVALID-PRINCIPAL)
    (asserts! (or (is-eq tx-sender (get instructor course-data))
                  (is-eq tx-sender (get address institution-data))) ERR-UNAUTHORIZED-ACCESS)
    (map-set course-catalog
      { course-id: course-id }
      (merge course-data { instructor: new-instructor })
    )
    (ok true)
  )
)