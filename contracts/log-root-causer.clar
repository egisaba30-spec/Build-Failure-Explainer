;; title: log-root-causer
;; version: 1.0.0
;; summary: Analyzes build logs and clusters errors to identify root causes
;; description: Smart contract that processes CI/CD error logs, groups related errors,
;;              identifies root causes, and tracks error patterns with severity assessment

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-LOG-ID (err u101))
(define-constant ERR-INVALID-CLUSTER-ID (err u102))
(define-constant ERR-LOG-NOT-FOUND (err u103))
(define-constant ERR-CLUSTER-NOT-FOUND (err u104))
(define-constant ERR-INVALID-SEVERITY (err u105))
(define-constant ERR-DUPLICATE-LOG (err u106))
(define-constant ERR-EMPTY-MESSAGE (err u107))
(define-constant ERR-INVALID-TIMESTAMP (err u108))

;; Severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Counters
(define-data-var log-id-nonce uint u0)
(define-data-var cluster-id-nonce uint u0)
(define-data-var total-logs-submitted uint u0)
(define-data-var total-clusters-created uint u0)

;; Error log data structure
(define-map error-logs
  uint
  {
    submitter: principal,
    error-message: (string-ascii 500),
    stack-trace: (string-ascii 1000),
    timestamp: uint,
    severity: uint,
    cluster-id: (optional uint),
    root-cause: (optional (string-ascii 500)),
    file-path: (string-ascii 200),
    line-number: uint,
    build-id: (string-ascii 100),
    resolved: bool
  }
)

;; Error cluster data structure
(define-map error-clusters
  uint
  {
    cluster-name: (string-ascii 200),
    root-cause: (string-ascii 500),
    error-count: uint,
    created-by: principal,
    created-at: uint,
    severity: uint,
    pattern: (string-ascii 300),
    affected-files: uint,
    status: (string-ascii 20)
  }
)

;; Map to track cluster members
(define-map cluster-members
  { cluster-id: uint, log-id: uint }
  bool
)

;; Map to track user submissions
(define-map user-submissions
  principal
  { total-logs: uint, resolved-logs: uint }
)

;; Root cause patterns
(define-map root-cause-patterns
  (string-ascii 100)
  { occurrences: uint, severity: uint, last-seen: uint }
)

;; Submit error log for analysis
(define-public (submit-error-log 
    (error-message (string-ascii 500))
    (stack-trace (string-ascii 1000))
    (file-path (string-ascii 200))
    (line-number uint)
    (build-id (string-ascii 100))
    (severity uint))
  (let
    (
      (log-id (+ (var-get log-id-nonce) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len error-message) u0) ERR-EMPTY-MESSAGE)
    (asserts! (<= severity SEVERITY-CRITICAL) ERR-INVALID-SEVERITY)
    (asserts! (>= severity SEVERITY-LOW) ERR-INVALID-SEVERITY)
    
    ;; Store error log
    (map-set error-logs log-id {
      submitter: tx-sender,
      error-message: error-message,
      stack-trace: stack-trace,
      timestamp: current-time,
      severity: severity,
      cluster-id: none,
      root-cause: none,
      file-path: file-path,
      line-number: line-number,
      build-id: build-id,
      resolved: false
    })
    
    ;; Update counters
    (var-set log-id-nonce log-id)
    (var-set total-logs-submitted (+ (var-get total-logs-submitted) u1))
    
    ;; Update user submissions
    (match (map-get? user-submissions tx-sender)
      user-data (map-set user-submissions tx-sender {
        total-logs: (+ (get total-logs user-data) u1),
        resolved-logs: (get resolved-logs user-data)
      })
      (map-set user-submissions tx-sender {
        total-logs: u1,
        resolved-logs: u0
      })
    )
    
    (ok log-id)
  )
)

;; Create error cluster
(define-public (create-error-cluster
    (cluster-name (string-ascii 200))
    (root-cause (string-ascii 500))
    (pattern (string-ascii 300))
    (severity uint))
  (let
    (
      (cluster-id (+ (var-get cluster-id-nonce) u1))
    )
    ;; Validate severity
    (asserts! (<= severity SEVERITY-CRITICAL) ERR-INVALID-SEVERITY)
    (asserts! (>= severity SEVERITY-LOW) ERR-INVALID-SEVERITY)
    
    ;; Create cluster
    (map-set error-clusters cluster-id {
      cluster-name: cluster-name,
      root-cause: root-cause,
      error-count: u0,
      created-by: tx-sender,
      created-at: stacks-block-height,
      severity: severity,
      pattern: pattern,
      affected-files: u0,
      status: "active"
    })
    
    ;; Update counters
    (var-set cluster-id-nonce cluster-id)
    (var-set total-clusters-created (+ (var-get total-clusters-created) u1))
    
    (ok cluster-id)
  )
)

;; Assign log to cluster
(define-public (assign-to-cluster (log-id uint) (cluster-id uint))
  (let
    (
      (log-data (unwrap! (map-get? error-logs log-id) ERR-LOG-NOT-FOUND))
      (cluster-data (unwrap! (map-get? error-clusters cluster-id) ERR-CLUSTER-NOT-FOUND))
    )
    ;; Update log with cluster assignment
    (map-set error-logs log-id (merge log-data {
      cluster-id: (some cluster-id),
      root-cause: (some (get root-cause cluster-data))
    }))
    
    ;; Add to cluster members
    (map-set cluster-members { cluster-id: cluster-id, log-id: log-id } true)
    
    ;; Update cluster error count
    (map-set error-clusters cluster-id (merge cluster-data {
      error-count: (+ (get error-count cluster-data) u1)
    }))
    
    (ok true)
  )
)

;; Mark error as resolved
(define-public (mark-resolved (log-id uint))
  (let
    (
      (log-data (unwrap! (map-get? error-logs log-id) ERR-LOG-NOT-FOUND))
    )
    ;; Only submitter or contract owner can resolve
    (asserts! (or (is-eq tx-sender (get submitter log-data)) 
                  (is-eq tx-sender (var-get contract-owner))) 
              ERR-NOT-AUTHORIZED)
    
    ;; Update log status
    (map-set error-logs log-id (merge log-data { resolved: true }))
    
    ;; Update user resolved count
    (match (map-get? user-submissions (get submitter log-data))
      user-data (map-set user-submissions (get submitter log-data) {
        total-logs: (get total-logs user-data),
        resolved-logs: (+ (get resolved-logs user-data) u1)
      })
      true
    )
    
    (ok true)
  )
)

;; Update cluster status
(define-public (update-cluster-status (cluster-id uint) (new-status (string-ascii 20)))
  (let
    (
      (cluster-data (unwrap! (map-get? error-clusters cluster-id) ERR-CLUSTER-NOT-FOUND))
    )
    ;; Only creator or contract owner can update
    (asserts! (or (is-eq tx-sender (get created-by cluster-data))
                  (is-eq tx-sender (var-get contract-owner)))
              ERR-NOT-AUTHORIZED)
    
    (map-set error-clusters cluster-id (merge cluster-data {
      status: new-status
    }))
    
    (ok true)
  )
)

;; Record root cause pattern
(define-public (record-pattern (pattern-key (string-ascii 100)) (severity uint))
  (begin
    (match (map-get? root-cause-patterns pattern-key)
      existing (map-set root-cause-patterns pattern-key {
        occurrences: (+ (get occurrences existing) u1),
        severity: severity,
        last-seen: stacks-block-height
      })
      (map-set root-cause-patterns pattern-key {
        occurrences: u1,
        severity: severity,
        last-seen: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get error log by ID
(define-read-only (get-error-log (log-id uint))
  (ok (map-get? error-logs log-id))
)

;; Get cluster by ID
(define-read-only (get-cluster (cluster-id uint))
  (ok (map-get? error-clusters cluster-id))
)

;; Get user submission stats
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-submissions user))
)

;; Get pattern statistics
(define-read-only (get-pattern-stats (pattern-key (string-ascii 100)))
  (ok (map-get? root-cause-patterns pattern-key))
)

;; Check if log is in cluster
(define-read-only (is-log-in-cluster (log-id uint) (cluster-id uint))
  (ok (default-to false (map-get? cluster-members { cluster-id: cluster-id, log-id: log-id })))
)

;; Get total logs count
(define-read-only (get-total-logs)
  (ok (var-get total-logs-submitted))
)

;; Get total clusters count
(define-read-only (get-total-clusters)
  (ok (var-get total-clusters-created))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

