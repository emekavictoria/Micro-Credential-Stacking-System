;; Micro-Credential Stacking System
;; A robust system for issuing, stacking, and managing micro-credentials

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-credential (err u104))
(define-constant err-expired (err u105))
(define-constant err-not-issuer (err u106))
(define-constant err-invalid-stack (err u107))
(define-constant err-invalid-input (err u108))

;; Data Variables
(define-data-var credential-nonce uint u0)
(define-data-var stack-nonce uint u0)

;; Data Maps
(define-map credentials
    { credential-id: uint }
    {
        name: (string-ascii 50),
        issuer: principal,
        category: (string-ascii 30),
        points: uint,
        active: bool,
        created-at: uint
    }
)

(define-map user-credentials
    { user: principal, credential-id: uint }
    {
        issued-at: uint,
        expires-at: uint,
        verified: bool,
        metadata: (string-ascii 100)
    }
)

(define-map credential-stacks
    { stack-id: uint }
    {
        name: (string-ascii 50),
        owner: principal,
        credential-ids: (list 20 uint),
        total-points: uint,
        completed: bool,
        created-at: uint
    }
)

(define-map authorized-issuers
    { issuer: principal }
    { authorized: bool }
)

(define-map user-total-points
    { user: principal }
    { points: uint }
)

;; Private validation functions
(define-private (is-valid-string (str (string-ascii 50)))
    (> (len str) u0)
)

(define-private (is-valid-category (cat (string-ascii 30)))
    (> (len cat) u0)
)

(define-private (is-valid-metadata (meta (string-ascii 100)))
    (>= (len meta) u0)
)

(define-private (is-valid-principal (who principal))
    (not (is-eq who contract-owner))
)

;; Authorization Functions
(define-public (add-issuer (issuer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-principal issuer) err-invalid-input)
        (ok (map-set authorized-issuers { issuer: issuer } { authorized: true }))
    )
)

(define-public (remove-issuer (issuer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-principal issuer) err-invalid-input)
        (ok (map-set authorized-issuers { issuer: issuer } { authorized: false }))
    )
)

(define-read-only (is-authorized-issuer (issuer principal))
    (default-to false (get authorized (map-get? authorized-issuers { issuer: issuer })))
)

;; Credential Management Functions
(define-public (create-credential 
    (name (string-ascii 50))
    (category (string-ascii 30))
    (points uint))
    (let
        (
            (credential-id (+ (var-get credential-nonce) u1))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-issuer tx-sender)) err-unauthorized)
        (asserts! (is-valid-string name) err-invalid-input)
        (asserts! (is-valid-category category) err-invalid-input)
        (asserts! (> points u0) err-invalid-credential)
        (map-set credentials
            { credential-id: credential-id }
            {
                name: name,
                issuer: tx-sender,
                category: category,
                points: points,
                active: true,
                created-at: block-height
            }
        )
        (var-set credential-nonce credential-id)
        (ok credential-id)
    )
)

(define-public (deactivate-credential (credential-id uint))
    (let
        (
            (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
        )
        (asserts! (> credential-id u0) err-invalid-input)
        (asserts! (is-eq tx-sender (get issuer credential)) err-not-issuer)
        (ok (map-set credentials
            { credential-id: credential-id }
            (merge credential { active: false })
        ))
    )
)

;; Issue Credentials to Users
(define-public (issue-credential
    (user principal)
    (credential-id uint)
    (expires-at uint)
    (metadata (string-ascii 100)))
    (let
        (
            (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
            (current-points (default-to u0 (get points (map-get? user-total-points { user: user }))))
        )
        (asserts! (> credential-id u0) err-invalid-input)
        (asserts! (is-valid-principal user) err-invalid-input)
        (asserts! (is-valid-metadata metadata) err-invalid-input)
        (asserts! (get active credential) err-invalid-credential)
        (asserts! (is-eq tx-sender (get issuer credential)) err-not-issuer)
        (asserts! (> expires-at block-height) err-expired)
        (map-set user-credentials
            { user: user, credential-id: credential-id }
            {
                issued-at: block-height,
                expires-at: expires-at,
                verified: true,
                metadata: metadata
            }
        )
        (map-set user-total-points
            { user: user }
            { points: (+ current-points (get points credential)) }
        )
        (ok true)
    )
)

;; Verify User Credential
(define-public (verify-user-credential (user principal) (credential-id uint))
    (let
        (
            (user-cred (unwrap! (map-get? user-credentials { user: user, credential-id: credential-id }) err-not-found))
        )
        (asserts! (is-valid-principal user) err-invalid-input)
        (asserts! (> credential-id u0) err-invalid-input)
        (asserts! (<= block-height (get expires-at user-cred)) err-expired)
        (ok (get verified user-cred))
    )
)

;; Create Credential Stack
(define-public (create-stack
    (name (string-ascii 50))
    (credential-ids (list 20 uint)))
    (let
        (
            (stack-id (+ (var-get stack-nonce) u1))
            (total-points (fold calculate-stack-points credential-ids u0))
        )
        (asserts! (is-valid-string name) err-invalid-input)
        (asserts! (> (len credential-ids) u0) err-invalid-stack)
        (asserts! (validate-credential-ids credential-ids) err-invalid-input)
        (map-set credential-stacks
            { stack-id: stack-id }
            {
                name: name,
                owner: tx-sender,
                credential-ids: credential-ids,
                total-points: total-points,
                completed: false,
                created-at: block-height
            }
        )
        (var-set stack-nonce stack-id)
        (ok stack-id)
    )
)

;; Helper to validate credential IDs
(define-private (validate-credential-ids (ids (list 20 uint)))
    (fold validate-single-id ids true)
)

(define-private (validate-single-id (id uint) (valid bool))
    (and valid (> id u0))
)

;; Helper function to calculate stack points
(define-private (calculate-stack-points (credential-id uint) (acc uint))
    (match (map-get? credentials { credential-id: credential-id })
        credential (+ acc (get points credential))
        acc
    )
)

;; Check if user completed a stack
(define-public (check-stack-completion (user principal) (stack-id uint))
    (let
        (
            (stack (unwrap! (map-get? credential-stacks { stack-id: stack-id }) err-not-found))
        )
        (asserts! (is-valid-principal user) err-invalid-input)
        (asserts! (> stack-id u0) err-invalid-input)
        (ok (fold check-user-has-credential (get credential-ids stack) { user: user, all-present: true }))
    )
)

;; Helper for checking credential ownership
(define-private (check-user-has-credential 
    (credential-id uint) 
    (state { user: principal, all-present: bool }))
    (if (get all-present state)
        (match (map-get? user-credentials { user: (get user state), credential-id: credential-id })
            user-cred (if (and (get verified user-cred) (<= block-height (get expires-at user-cred)))
                        state
                        { user: (get user state), all-present: false })
            { user: (get user state), all-present: false }
        )
        state
    )
)

;; Mark stack as completed
(define-public (complete-stack (stack-id uint))
    (let
        (
            (stack (unwrap! (map-get? credential-stacks { stack-id: stack-id }) err-not-found))
            (completion-check (unwrap! (check-stack-completion tx-sender stack-id) err-invalid-stack))
        )
        (asserts! (> stack-id u0) err-invalid-input)
        (asserts! (is-eq tx-sender (get owner stack)) err-unauthorized)
        (asserts! (get all-present completion-check) err-invalid-stack)
        (ok (map-set credential-stacks
            { stack-id: stack-id }
            (merge stack { completed: true })
        ))
    )
)

;; Read-Only Functions
(define-read-only (get-credential (credential-id uint))
    (ok (map-get? credentials { credential-id: credential-id }))
)

(define-read-only (get-user-credential (user principal) (credential-id uint))
    (ok (map-get? user-credentials { user: user, credential-id: credential-id }))
)

(define-read-only (get-stack (stack-id uint))
    (ok (map-get? credential-stacks { stack-id: stack-id }))
)

(define-read-only (get-user-points (user principal))
    (ok (default-to u0 (get points (map-get? user-total-points { user: user }))))
)

(define-read-only (get-credential-count)
    (ok (var-get credential-nonce))
)

(define-read-only (get-stack-count)
    (ok (var-get stack-nonce))
)

(define-read-only (is-issuer-authorized (issuer principal))
    (ok (is-authorized-issuer issuer))
)