;; title: fix-snippet-suggester
;; version: 1.0.0
;; summary: Generates code fixes and test updates for identified build failures
;; description: Smart contract that creates minimal diffs, suggests fixes, and manages
;;              test updates based on error analysis from log-root-causer

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-FIX-ID (err u201))
(define-constant ERR-FIX-NOT-FOUND (err u202))
(define-constant ERR-INVALID-STATUS (err u203))
(define-constant ERR-EMPTY-SNIPPET (err u204))
(define-constant ERR-INVALID-PRIORITY (err u205))
(define-constant ERR-ALREADY-APPLIED (err u206))
(define-constant ERR-INVALID-TEST-ID (err u207))
(define-constant ERR-TEST-NOT-FOUND (err u208))

;; Fix status constants
(define-constant STATUS-PENDING u1)
(define-constant STATUS-REVIEWED u2)
(define-constant STATUS-APPLIED u3)
(define-constant STATUS-REJECTED u4)

;; Priority levels
(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-CRITICAL u4)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Counters
(define-data-var fix-id-nonce uint u0)
(define-data-var test-update-id-nonce uint u0)
(define-data-var total-fixes-generated uint u0)
(define-data-var total-fixes-applied uint u0)
(define-data-var total-tests-updated uint u0)

;; Fix snippet data structure
(define-map fix-snippets
  uint
  {
    creator: principal,
    error-log-id: uint,
    file-path: (string-ascii 200),
    original-code: (string-ascii 1000),
    fixed-code: (string-ascii 1000),
    diff: (string-ascii 1500),
    description: (string-ascii 500),
    created-at: uint,
    status: uint,
    priority: uint,
    line-start: uint,
    line-end: uint,
    applied-by: (optional principal),
    applied-at: (optional uint),
    votes-up: uint,
    votes-down: uint
  }
)

;; Test update data structure
(define-map test-updates
  uint
  {
    creator: principal,
    fix-id: uint,
    test-file-path: (string-ascii 200),
    test-name: (string-ascii 200),
    original-test: (string-ascii 1000),
    updated-test: (string-ascii 1000),
    reason: (string-ascii 500),
    created-at: uint,
    status: uint,
    applied: bool
  }
)

;; Fix validation tracking
(define-map fix-validations
  { fix-id: uint, validator: principal }
  { validated: bool, timestamp: uint, comment: (string-ascii 300) }
)

;; User fix statistics
(define-map user-fix-stats
  principal
  { 
    fixes-created: uint,
    fixes-applied: uint,
    tests-created: uint,
    reputation-score: uint
  }
)

;; Vote tracking
(define-map fix-votes
  { fix-id: uint, voter: principal }
  bool
)

;; Fix application history
(define-map fix-history
  uint
  { 
    fix-id: uint,
    applied-by: principal,
    applied-at: uint,
    success: bool,
    notes: (string-ascii 300)
  }
)

;; Generate fix snippet
(define-public (generate-fix-snippet
    (error-log-id uint)
    (file-path (string-ascii 200))
    (original-code (string-ascii 1000))
    (fixed-code (string-ascii 1000))
    (diff (string-ascii 1500))
    (description (string-ascii 500))
    (priority uint)
    (line-start uint)
    (line-end uint))
  (let
    (
      (fix-id (+ (var-get fix-id-nonce) u1))
    )
    ;; Validate inputs
    (asserts! (> (len fixed-code) u0) ERR-EMPTY-SNIPPET)
    (asserts! (<= priority PRIORITY-CRITICAL) ERR-INVALID-PRIORITY)
    (asserts! (>= priority PRIORITY-LOW) ERR-INVALID-PRIORITY)
    (asserts! (<= line-start line-end) ERR-INVALID-FIX-ID)
    
    ;; Create fix snippet
    (map-set fix-snippets fix-id {
      creator: tx-sender,
      error-log-id: error-log-id,
      file-path: file-path,
      original-code: original-code,
      fixed-code: fixed-code,
      diff: diff,
      description: description,
      created-at: stacks-block-height,
      status: STATUS-PENDING,
      priority: priority,
      line-start: line-start,
      line-end: line-end,
      applied-by: none,
      applied-at: none,
      votes-up: u0,
      votes-down: u0
    })
    
    ;; Update counters
    (var-set fix-id-nonce fix-id)
    (var-set total-fixes-generated (+ (var-get total-fixes-generated) u1))
    
    ;; Update user stats
    (match (map-get? user-fix-stats tx-sender)
      stats (map-set user-fix-stats tx-sender {
        fixes-created: (+ (get fixes-created stats) u1),
        fixes-applied: (get fixes-applied stats),
        tests-created: (get tests-created stats),
        reputation-score: (+ (get reputation-score stats) u1)
      })
      (map-set user-fix-stats tx-sender {
        fixes-created: u1,
        fixes-applied: u0,
        tests-created: u0,
        reputation-score: u1
      })
    )
    
    (ok fix-id)
  )
)

;; Submit test update
(define-public (submit-test-update
    (fix-id uint)
    (test-file-path (string-ascii 200))
    (test-name (string-ascii 200))
    (original-test (string-ascii 1000))
    (updated-test (string-ascii 1000))
    (reason (string-ascii 500)))
  (let
    (
      (test-id (+ (var-get test-update-id-nonce) u1))
      (fix-data (unwrap! (map-get? fix-snippets fix-id) ERR-FIX-NOT-FOUND))
    )
    ;; Validate test content
    (asserts! (> (len updated-test) u0) ERR-EMPTY-SNIPPET)
    
    ;; Create test update
    (map-set test-updates test-id {
      creator: tx-sender,
      fix-id: fix-id,
      test-file-path: test-file-path,
      test-name: test-name,
      original-test: original-test,
      updated-test: updated-test,
      reason: reason,
      created-at: stacks-block-height,
      status: STATUS-PENDING,
      applied: false
    })
    
    ;; Update counters
    (var-set test-update-id-nonce test-id)
    (var-set total-tests-updated (+ (var-get total-tests-updated) u1))
    
    ;; Update user stats
    (match (map-get? user-fix-stats tx-sender)
      stats (map-set user-fix-stats tx-sender {
        fixes-created: (get fixes-created stats),
        fixes-applied: (get fixes-applied stats),
        tests-created: (+ (get tests-created stats) u1),
        reputation-score: (+ (get reputation-score stats) u1)
      })
      (map-set user-fix-stats tx-sender {
        fixes-created: u0,
        fixes-applied: u0,
        tests-created: u1,
        reputation-score: u1
      })
    )
    
    (ok test-id)
  )
)

;; Apply fix snippet
(define-public (apply-fix (fix-id uint))
  (let
    (
      (fix-data (unwrap! (map-get? fix-snippets fix-id) ERR-FIX-NOT-FOUND))
    )
    ;; Check if already applied
    (asserts! (is-eq (get status fix-data) STATUS-PENDING) ERR-ALREADY-APPLIED)
    
    ;; Update fix status
    (map-set fix-snippets fix-id (merge fix-data {
      status: STATUS-APPLIED,
      applied-by: (some tx-sender),
      applied-at: (some stacks-block-height)
    }))
    
    ;; Record application history
    (map-set fix-history (var-get total-fixes-applied) {
      fix-id: fix-id,
      applied-by: tx-sender,
      applied-at: stacks-block-height,
      success: true,
      notes: ""
    })
    
    ;; Update counters
    (var-set total-fixes-applied (+ (var-get total-fixes-applied) u1))
    
    ;; Update creator stats
    (match (map-get? user-fix-stats (get creator fix-data))
      stats (map-set user-fix-stats (get creator fix-data) {
        fixes-created: (get fixes-created stats),
        fixes-applied: (+ (get fixes-applied stats) u1),
        tests-created: (get tests-created stats),
        reputation-score: (+ (get reputation-score stats) u5)
      })
      true
    )
    
    (ok true)
  )
)

;; Validate fix
(define-public (validate-fix 
    (fix-id uint) 
    (is-valid bool) 
    (comment (string-ascii 300)))
  (let
    (
      (fix-data (unwrap! (map-get? fix-snippets fix-id) ERR-FIX-NOT-FOUND))
    )
    ;; Record validation
    (map-set fix-validations { fix-id: fix-id, validator: tx-sender } {
      validated: is-valid,
      timestamp: stacks-block-height,
      comment: comment
    })
    
    ;; Update fix status if validated
    (if is-valid
      (map-set fix-snippets fix-id (merge fix-data {
        status: STATUS-REVIEWED
      }))
      (map-set fix-snippets fix-id (merge fix-data {
        status: STATUS-REJECTED
      }))
    )
    
    (ok true)
  )
)

;; Vote on fix
(define-public (vote-fix (fix-id uint) (vote-up bool))
  (let
    (
      (fix-data (unwrap! (map-get? fix-snippets fix-id) ERR-FIX-NOT-FOUND))
      (has-voted (default-to false (map-get? fix-votes { fix-id: fix-id, voter: tx-sender })))
    )
    ;; Ensure user hasn't voted yet
    (asserts! (not has-voted) ERR-ALREADY-APPLIED)
    
    ;; Record vote
    (map-set fix-votes { fix-id: fix-id, voter: tx-sender } true)
    
    ;; Update vote counts
    (if vote-up
      (map-set fix-snippets fix-id (merge fix-data {
        votes-up: (+ (get votes-up fix-data) u1)
      }))
      (map-set fix-snippets fix-id (merge fix-data {
        votes-down: (+ (get votes-down fix-data) u1)
      }))
    )
    
    (ok true)
  )
)

;; Update fix status
(define-public (update-fix-status (fix-id uint) (new-status uint))
  (let
    (
      (fix-data (unwrap! (map-get? fix-snippets fix-id) ERR-FIX-NOT-FOUND))
    )
    ;; Only creator or contract owner can update
    (asserts! (or (is-eq tx-sender (get creator fix-data))
                  (is-eq tx-sender (var-get contract-owner)))
              ERR-NOT-AUTHORIZED)
    
    ;; Validate status
    (asserts! (<= new-status STATUS-REJECTED) ERR-INVALID-STATUS)
    (asserts! (>= new-status STATUS-PENDING) ERR-INVALID-STATUS)
    
    (map-set fix-snippets fix-id (merge fix-data {
      status: new-status
    }))
    
    (ok true)
  )
)

;; Mark test as applied
(define-public (mark-test-applied (test-id uint))
  (let
    (
      (test-data (unwrap! (map-get? test-updates test-id) ERR-TEST-NOT-FOUND))
    )
    ;; Only creator or contract owner can mark as applied
    (asserts! (or (is-eq tx-sender (get creator test-data))
                  (is-eq tx-sender (var-get contract-owner)))
              ERR-NOT-AUTHORIZED)
    
    (map-set test-updates test-id (merge test-data {
      applied: true,
      status: STATUS-APPLIED
    }))
    
    (ok true)
  )
)

;; Read-only functions

;; Get fix snippet by ID
(define-read-only (get-fix-snippet (fix-id uint))
  (ok (map-get? fix-snippets fix-id))
)

;; Get test update by ID
(define-read-only (get-test-update (test-id uint))
  (ok (map-get? test-updates test-id))
)

;; Get user fix statistics
(define-read-only (get-user-fix-stats (user principal))
  (ok (map-get? user-fix-stats user))
)

;; Get fix validation
(define-read-only (get-fix-validation (fix-id uint) (validator principal))
  (ok (map-get? fix-validations { fix-id: fix-id, validator: validator }))
)

;; Check if user has voted
(define-read-only (has-user-voted (fix-id uint) (voter principal))
  (ok (default-to false (map-get? fix-votes { fix-id: fix-id, voter: voter })))
)

;; Get fix application history
(define-read-only (get-fix-application (history-id uint))
  (ok (map-get? fix-history history-id))
)

;; Get total fixes generated
(define-read-only (get-total-fixes)
  (ok (var-get total-fixes-generated))
)

;; Get total fixes applied
(define-read-only (get-total-applied)
  (ok (var-get total-fixes-applied))
)

;; Get total tests updated
(define-read-only (get-total-tests)
  (ok (var-get total-tests-updated))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

