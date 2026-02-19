;; title: commit-message-perfectionism-loop
;; version: 1.0.0
;; summary: Tracks and manages commit message revisions for perfectionist developers
;; description: A smart contract that simulates the iterative process of rewriting
;;              commit messages to achieve optimal brevity-clarity balance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-max-revisions-reached (err u104))
(define-constant err-unauthorized (err u105))

(define-constant max-revisions u37)
(define-constant min-message-length u5)
(define-constant max-message-length u200)
(define-constant optimal-length-min u20)
(define-constant optimal-length-max u72)

;; Data Variables
(define-data-var total-message-sessions uint u0)
(define-data-var global-revision-count uint u0)
(define-data-var perfectionism-index uint u0)

;; Data Maps
(define-map message-sessions
  { session-id: uint }
  {
    author: principal,
    current-message: (string-utf8 200),
    revision-count: uint,
    clarity-score: uint,
    brevity-score: uint,
    is-finalized: bool,
    created-at: uint,
    last-updated: uint
  }
)

(define-map revision-history
  { session-id: uint, revision-number: uint }
  {
    message-text: (string-utf8 200),
    timestamp: uint,
    length: uint,
    word-count: uint,
    changes-from-previous: uint
  }
)

(define-map user-statistics
  { user: principal }
  {
    total-sessions: uint,
    total-revisions: uint,
    average-revisions-per-session: uint,
    highest-revision-count: uint,
    finalized-sessions: uint
  }
)

(define-map perfectionism-metrics
  { session-id: uint }
  {
    anxiety-level: uint,
    time-spent-overthinking: uint,
    character-changes: uint,
    capitalization-changes: uint,
    punctuation-tweaks: uint
  }
)

;; Private Functions
(define-private (calculate-clarity-score (message (string-utf8 200)))
  (let
    (
      (msg-length (len message))
      (base-score u50)
    )
    (if (and (>= msg-length optimal-length-min) (<= msg-length optimal-length-max))
      (+ base-score u30)
      (if (> msg-length max-message-length)
        (- base-score u20)
        base-score
      )
    )
  )
)

(define-private (calculate-brevity-score (message (string-utf8 200)))
  (let
    (
      (msg-length (len message))
    )
    (if (<= msg-length optimal-length-max)
      (- u100 (/ (* msg-length u100) max-message-length))
      u30
    )
  )
)

(define-private (is-message-optimal (clarity uint) (brevity uint))
  (and (>= clarity u70) (>= brevity u60))
)

(define-private (update-user-stats (user principal) (session-finalized bool) (revision-count uint))
  (let
    (
      (current-stats (default-to
        { total-sessions: u0, total-revisions: u0, average-revisions-per-session: u0, 
          highest-revision-count: u0, finalized-sessions: u0 }
        (map-get? user-statistics { user: user })
      ))
      (new-total-sessions (+ (get total-sessions current-stats) u1))
      (new-total-revisions (+ (get total-revisions current-stats) revision-count))
      (new-finalized (if session-finalized (+ (get finalized-sessions current-stats) u1) (get finalized-sessions current-stats)))
      (new-highest (if (> revision-count (get highest-revision-count current-stats)) revision-count (get highest-revision-count current-stats)))
    )
    (map-set user-statistics
      { user: user }
      {
        total-sessions: new-total-sessions,
        total-revisions: new-total-revisions,
        average-revisions-per-session: (/ new-total-revisions new-total-sessions),
        highest-revision-count: new-highest,
        finalized-sessions: new-finalized
      }
    )
    true
  )
)

;; Public Functions
(define-public (create-message-session (initial-message (string-utf8 200)))
  (let
    (
      (session-id (+ (var-get total-message-sessions) u1))
      (msg-length (len initial-message))
      (clarity (calculate-clarity-score initial-message))
      (brevity (calculate-brevity-score initial-message))
    )
    (asserts! (and (>= msg-length min-message-length) (<= msg-length max-message-length)) err-invalid-input)
    (map-set message-sessions
      { session-id: session-id }
      {
        author: tx-sender,
        current-message: initial-message,
        revision-count: u0,
        clarity-score: clarity,
        brevity-score: brevity,
        is-finalized: false,
        created-at: burn-block-height,
        last-updated: burn-block-height
      }
    )
    (map-set revision-history
      { session-id: session-id, revision-number: u0 }
      {
        message-text: initial-message,
        timestamp: stacks-block-height,
        length: msg-length,
        word-count: u0,
        changes-from-previous: u0
      }
    )
    (map-set perfectionism-metrics
      { session-id: session-id }
      {
        anxiety-level: u10,
        time-spent-overthinking: u0,
        character-changes: u0,
        capitalization-changes: u0,
        punctuation-tweaks: u0
      }
    )
    (var-set total-message-sessions session-id)
    (ok session-id)
  )
)

(define-public (revise-message (session-id uint) (new-message (string-utf8 200)))
  (let
    (
      (session (unwrap! (map-get? message-sessions { session-id: session-id }) err-not-found))
      (current-revision (get revision-count session))
      (new-revision (+ current-revision u1))
      (msg-length (len new-message))
      (clarity (calculate-clarity-score new-message))
      (brevity (calculate-brevity-score new-message))
      (metrics (unwrap! (map-get? perfectionism-metrics { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq (get author session) tx-sender) err-unauthorized)
    (asserts! (not (get is-finalized session)) err-invalid-input)
    (asserts! (< current-revision max-revisions) err-max-revisions-reached)
    (asserts! (and (>= msg-length min-message-length) (<= msg-length max-message-length)) err-invalid-input)
    
    (map-set message-sessions
      { session-id: session-id }
      (merge session {
        current-message: new-message,
        revision-count: new-revision,
        clarity-score: clarity,
        brevity-score: brevity,
        last-updated: stacks-block-height
      })
    )
    
    (map-set revision-history
      { session-id: session-id, revision-number: new-revision }
      {
        message-text: new-message,
        timestamp: stacks-block-height,
        length: msg-length,
        word-count: u0,
        changes-from-previous: u1
      }
    )
    
    (map-set perfectionism-metrics
      { session-id: session-id }
      (merge metrics {
        anxiety-level: (+ (get anxiety-level metrics) u5),
        time-spent-overthinking: (+ (get time-spent-overthinking metrics) u1),
        character-changes: (+ (get character-changes metrics) (if (> msg-length (len (get current-message session))) 
                                                                 (- msg-length (len (get current-message session)))
                                                                 (- (len (get current-message session)) msg-length)))
      })
    )
    
    (var-set global-revision-count (+ (var-get global-revision-count) u1))
    (ok new-revision)
  )
)

(define-public (finalize-message (session-id uint))
  (let
    (
      (session (unwrap! (map-get? message-sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq (get author session) tx-sender) err-unauthorized)
    (asserts! (not (get is-finalized session)) err-invalid-input)
    
    (map-set message-sessions
      { session-id: session-id }
      (merge session { is-finalized: true, last-updated: stacks-block-height })
    )
    
    (update-user-stats tx-sender true (get revision-count session))
    (ok true)
  )
)

(define-public (increment-perfectionism-index)
  (begin
    (var-set perfectionism-index (+ (var-get perfectionism-index) u1))
    (ok (var-get perfectionism-index))
  )
)

;; Read-Only Functions
(define-read-only (get-message-session (session-id uint))
  (ok (map-get? message-sessions { session-id: session-id }))
)

(define-read-only (get-revision (session-id uint) (revision-number uint))
  (ok (map-get? revision-history { session-id: session-id, revision-number: revision-number }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-perfectionism-metrics (session-id uint))
  (ok (map-get? perfectionism-metrics { session-id: session-id }))
)

(define-read-only (get-total-sessions)
  (ok (var-get total-message-sessions))
)

(define-read-only (get-global-revision-count)
  (ok (var-get global-revision-count))
)

(define-read-only (get-perfectionism-index)
  (ok (var-get perfectionism-index))
)

(define-read-only (is-session-optimal (session-id uint))
  (let
    (
      (session (unwrap! (map-get? message-sessions { session-id: session-id }) err-not-found))
    )
    (ok (is-message-optimal (get clarity-score session) (get brevity-score session)))
  )
)
