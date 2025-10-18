# Educational Credential Management System

A decentralized smart contract platform built on the Stacks blockchain for managing academic institutions, courses, student enrollments, and verifiable certificates. This system enables transparent and tamper-proof tracking of educational achievements across multiple institutions.

## Overview

This smart contract provides a complete solution for educational credential management, allowing institutions to issue verifiable certificates that can be authenticated on-chain. The system supports multiple institutions, course creation, student enrollment tracking, and certificate issuance with built-in validation and expiration mechanisms.

## Features

- Institution registration and approval system with accreditation levels
- Course creation and management with approval workflows
- Student enrollment tracking with completion status
- Verifiable certificate issuance with cryptographic hashing
- Certificate expiration and revocation capabilities
- Role-based access control for different operations
- Course instructor management and transfers

## Constants and Configuration

### Validation Boundaries

- Course Duration: 1-52 weeks
- Course Credits: 1-10 credits
- Student Grades: 0-100 scale
- Accreditation Levels: 1-5
- String Length: Maximum 256 characters
- Description Length: Maximum 512 characters
- Certificate Validity: 520 weeks (approximately 10 years)
- Certificate Hash: 32 bytes

### Error Codes

**Authorization Errors:**
- ERR-UNAUTHORIZED-ACCESS (u101): Unauthorized operation attempt
- ERR-INSUFFICIENT-PERMISSIONS (u115): Insufficient permissions for action

**Entity Lookup Errors:**
- ERR-INSTITUTION-NOT-FOUND (u102): Institution does not exist
- ERR-COURSE-NOT-FOUND (u103): Course does not exist
- ERR-CERTIFICATE-NOT-FOUND (u107): Certificate does not exist
- ERR-STUDENT-NOT-ENROLLED (u109): Student not enrolled in course

**Duplicate Prevention Errors:**
- ERR-COURSE-ALREADY-EXISTS (u104): Course already exists
- ERR-CERTIFICATE-ALREADY-EXISTS (u108): Certificate already issued

**Validation Errors:**
- ERR-INVALID-DURATION (u105): Invalid course duration
- ERR-INVALID-CREDITS (u106): Invalid credit hours
- ERR-INVALID-GRADE (u111): Grade outside valid range
- ERR-INVALID-INPUT-LENGTH (u113): Input exceeds length limits
- ERR-INVALID-PRINCIPAL (u116): Invalid wallet address
- ERR-INVALID-ID (u117): Invalid identifier
- ERR-INVALID-HASH (u118): Invalid hash format

**Status Errors:**
- ERR-COURSE-NOT-APPROVED (u110): Course not approved for enrollment
- ERR-INSTITUTION-NOT-APPROVED (u112): Institution not approved
- ERR-CERTIFICATE-EXPIRED (u114): Certificate has expired

## Data Structures

### Institution Registry

Stores information about educational institutions:
- name: Institution name (string-ascii 256)
- address: Institution wallet address (principal)
- approved: Approval status (bool)
- accreditation-level: Level 1-5 (uint)
- created-at: Block height of creation (uint)

### Course Catalog

Contains course information:
- title: Course title (string-ascii 256)
- institution-id: Owning institution ID (uint)
- description: Course description (string-ascii 512)
- duration-weeks: Course length in weeks (uint)
- credits: Credit hours awarded (uint)
- approved: Approval status (bool)
- created-at: Block height of creation (uint)
- instructor: Instructor wallet address (principal)

### Student Enrollments

Tracks student course enrollments:
- enrolled-at: Enrollment block height (uint)
- completed: Completion status (bool)
- grade: Final grade, optional (uint)
- completion-date: Completion block height, optional (uint)

### Certificate Registry

Records issued certificates:
- student: Student wallet address (principal)
- course-id: Completed course ID (uint)
- institution-id: Issuing institution ID (uint)
- issue-date: Issuance block height (uint)
- expiry-date: Expiration block height (uint)
- grade: Final grade earned (uint)
- certificate-hash: Verification hash (buff 32)
- verified: Verification status (bool)

## Public Functions

### Institution Management

**register-institution**
```clarity
(register-institution (institution-name (string-ascii 256)) (institution-address principal))
```
Registers a new educational institution. Only callable by contract owner.

**approve-institution**
```clarity
(approve-institution (institution-id uint) (accreditation-level uint))
```
Approves an institution with specified accreditation level. Only callable by contract owner.

### Course Management

**create-course**
```clarity
(create-course 
  (course-title (string-ascii 256))
  (institution-id uint)
  (course-description (string-ascii 512))
  (duration-weeks uint)
  (credit-hours uint)
  (course-instructor principal))
```
Creates a new course under an approved institution. Callable by institution address or contract owner.

**approve-course**
```clarity
(approve-course (course-id uint))
```
Approves a course for student enrollment. Callable by contract owner or owning institution.

**transfer-course**
```clarity
(transfer-course (course-id uint) (new-instructor principal))
```
Transfers course ownership to a new instructor. Callable by current instructor or institution.

### Enrollment Management

**enroll-student**
```clarity
(enroll-student (student-address principal) (course-id uint))
```
Enrolls a student in an approved course. Callable by student, institution, or instructor.

**complete-course**
```clarity
(complete-course (student-address principal) (course-id uint) (final-grade uint))
```
Marks course completion and assigns final grade. Callable by instructor or institution.

### Certificate Management

**issue-certificate**
```clarity
(issue-certificate (student-address principal) (course-id uint) (certificate-hash (buff 32)))
```
Issues a verifiable certificate for completed course. Callable by institution or instructor.

**revoke-certificate**
```clarity
(revoke-certificate (certificate-id uint))
```
Revokes a certificate, marking it as unverified. Callable by contract owner or issuing institution.

## Read-Only Functions

**verify-certificate**
```clarity
(verify-certificate (certificate-id uint))
```
Verifies certificate authenticity and validity, checking verification status and expiration.

**get-institution**
```clarity
(get-institution (institution-id uint))
```
Retrieves detailed institution information.

**get-course**
```clarity
(get-course (course-id uint))
```
Retrieves detailed course information.

**get-enrollment**
```clarity
(get-enrollment (student-address principal) (course-id uint))
```
Retrieves enrollment information for specific student and course.

**get-certificate**
```clarity
(get-certificate (certificate-id uint))
```
Retrieves detailed certificate information.

**is-institution-approved**
```clarity
(is-institution-approved (institution-address principal))
```
Checks if an institution address is approved for accreditation.

**get-institution-count**
```clarity
(get-institution-count)
```
Returns total number of registered institutions.

**get-course-count**
```clarity
(get-course-count)
```
Returns total number of created courses.

**get-certificate-count**
```clarity
(get-certificate-count)
```
Returns total number of issued certificates.

## Access Control

### Contract Owner Privileges
- Register new institutions
- Approve institutions with accreditation levels
- Approve courses
- Revoke certificates

### Institution Privileges
- Create courses (if approved)
- Approve their own courses
- Enroll students in their courses
- Complete courses for enrolled students
- Issue certificates for completed courses
- Revoke certificates they issued
- Transfer course instructors

### Instructor Privileges
- Enroll students in their courses
- Complete courses for enrolled students
- Issue certificates for completed courses
- Transfer their courses to new instructors

### Student Privileges
- Self-enroll in approved courses

## Workflow Examples

### Institution Onboarding
1. Contract owner registers institution using register-institution
2. Contract owner approves institution with approve-institution
3. Institution can now create courses

### Course Creation and Approval
1. Approved institution creates course using create-course
2. Institution or contract owner approves course using approve-course
3. Course is now available for student enrollment

### Student Journey
1. Student enrolls in approved course using enroll-student
2. Student completes coursework (off-chain)
3. Instructor marks completion and assigns grade using complete-course
4. Institution or instructor issues certificate using issue-certificate
5. Certificate can be verified using verify-certificate

## Security Features

- Validation of all input parameters to prevent invalid data
- Prevention of duplicate enrollments and certificates
- Principal address validation to prevent burn address usage
- Hash length validation for certificate verification
- Expiration tracking for certificate validity
- Role-based access control for sensitive operations
- Certificate revocation capability for fraud prevention

## Best Practices

1. Always verify institution approval status before creating courses
2. Ensure courses are approved before allowing student enrollment
3. Validate student completion status before issuing certificates
4. Store certificate hashes securely off-chain for verification
5. Monitor certificate expiration dates for renewal processes
6. Use appropriate accreditation levels when approving institutions
7. Regularly audit certificate verification status

## Limitations

- Maximum course duration of 52 weeks (1 year)
- Maximum 10 credit hours per course
- String fields limited to 256 characters (512 for descriptions)
- Certificate validity fixed at 520 weeks (10 years)
- No automated certificate renewal mechanism
- No batch operations for multiple students