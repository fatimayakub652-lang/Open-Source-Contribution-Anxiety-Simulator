;; title: maintainer-response-dread-amplifier
;; version: 1.0.0
;; summary: Generates catastrophic scenarios about code review feedback
;; description: A smart contract that amplifies anxiety by generating worst-case
;;              scenarios for maintainer responses on minor pull request changes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-resolved (err u204))
(define-constant err-scenario-limit-reached (err u205))

(define-constant max-scenarios-per-pr u50)
(define-constant critical-anxiety-threshold u80)
(define-constant max-line-changes u2)
(define-constant catastrophe-multiplier u10)

;; Scenario severity levels
(define-constant severity-mild u1)
(define-constant severity-moderate u2)
(define-constant severity-concerning u3)
(define-constant severity-catastrophic u4)
(define-constant severity-existential u5)

;; Data Variables
(define-data-var total-pull-requests uint u0)
(define-data-var total-scenarios-generated uint u0)
(define-data-var global-dread-level uint u0)
(define-data-var catastrophe-count uint u0)

;; Data Maps
(define-map pull-requests
  { pr-id: uint }
  {
    contributor: principal,
    lines-changed: uint,
    is-typo-fix: bool,
    scenario-count: uint,
    total-anxiety-score: uint,
    is-resolved: bool,
    submitted-at: uint,
    last-scenario-at: uint
  }
)

(define-map catastrophic-scenarios
  { pr-id: uint, scenario-id: uint }
  {
    severity-level: uint,
    anxiety-impact: uint,
    likelihood-perception: uint,
    scenario-type: (string-ascii 50),
    dread-multiplier: uint,
    time-spent-worrying: uint,
    generated-at: uint
  }
)

(define-map contributor-anxiety-profile
  { contributor: principal }
  {
    total-prs: uint,
    total-scenarios-experienced: uint,
    peak-anxiety-level: uint,
    average-anxiety: uint,
    catastrophic-thoughts: uint,
    resolved-prs: uint
  }
)

(define-map dread-statistics
  { pr-id: uint }
  {
    worst-case-scenarios: uint,
    imposter-syndrome-triggers: uint,
    career-ending-fears: uint,
    reputation-damage-worries: uint,
    total-time-overthinking: uint
  }
)

(define-map response-predictions
  { pr-id: uint, prediction-id: uint }
  {
    predicted-response: (string-ascii 100),
    emotional-damage: uint,
    probability-overestimation: uint,
    reality-distortion-factor: uint
  }
)

;; Private Functions
(define-private (calculate-base-anxiety (lines-changed uint) (is-typo bool))
  (let
    (
      (base-value (if is-typo u60 u40))
      (line-factor (if (<= lines-changed max-line-changes) u20 u5))
    )
    (+ base-value line-factor)
  )
)

(define-private (amplify-dread (base-anxiety uint) (severity uint))
  (* base-anxiety (+ u1 (* severity catastrophe-multiplier)))
)

(define-private (is-critical-anxiety (anxiety-level uint))
  (>= anxiety-level critical-anxiety-threshold)
)

(define-private (calculate-emotional-damage (severity uint) (lines-changed uint))
  (let
    (
      (base-damage (* severity u15))
      (insignificance-multiplier (if (<= lines-changed u2) u3 u1))
    )
    (* base-damage insignificance-multiplier)
  )
)

(define-private (update-contributor-profile (contributor principal) (anxiety-level uint) (pr-resolved bool))
  (let
    (
      (current-profile (default-to
        { total-prs: u0, total-scenarios-experienced: u0, peak-anxiety-level: u0,
          average-anxiety: u0, catastrophic-thoughts: u0, resolved-prs: u0 }
        (map-get? contributor-anxiety-profile { contributor: contributor })
      ))
      (new-total-prs (+ (get total-prs current-profile) u1))
      (new-scenarios (+ (get total-scenarios-experienced current-profile) u1))
      (new-peak (if (> anxiety-level (get peak-anxiety-level current-profile)) 
                   anxiety-level 
                   (get peak-anxiety-level current-profile)))
      (new-resolved (if pr-resolved (+ (get resolved-prs current-profile) u1) (get resolved-prs current-profile)))
      (new-catastrophic (if (>= anxiety-level critical-anxiety-threshold)
                           (+ (get catastrophic-thoughts current-profile) u1)
                           (get catastrophic-thoughts current-profile)))
    )
    (map-set contributor-anxiety-profile
      { contributor: contributor }
      {
        total-prs: new-total-prs,
        total-scenarios-experienced: new-scenarios,
        peak-anxiety-level: new-peak,
        average-anxiety: (/ (+ (* (get average-anxiety current-profile) (get total-scenarios-experienced current-profile)) anxiety-level) new-scenarios),
        catastrophic-thoughts: new-catastrophic,
        resolved-prs: new-resolved
      }
    )
    true
  )
)

;; Public Functions
(define-public (submit-pull-request (lines-changed uint) (is-typo-fix bool))
  (let
    (
      (pr-id (+ (var-get total-pull-requests) u1))
      (base-anxiety (calculate-base-anxiety lines-changed is-typo-fix))
    )
    (asserts! (> lines-changed u0) err-invalid-input)
    (map-set pull-requests
      { pr-id: pr-id }
      {
        contributor: tx-sender,
        lines-changed: lines-changed,
        is-typo-fix: is-typo-fix,
        scenario-count: u0,
        total-anxiety-score: base-anxiety,
        is-resolved: false,
        submitted-at: burn-block-height,
        last-scenario-at: burn-block-height
      }
    )
    (map-set dread-statistics
      { pr-id: pr-id }
      {
        worst-case-scenarios: u0,
        imposter-syndrome-triggers: u0,
        career-ending-fears: u0,
        reputation-damage-worries: u0,
        total-time-overthinking: u0
      }
    )
    (var-set total-pull-requests pr-id)
    (ok pr-id)
  )
)

(define-public (generate-catastrophic-scenario (pr-id uint) (severity-level uint) (scenario-type (string-ascii 50)))
  (let
    (
      (pr (unwrap! (map-get? pull-requests { pr-id: pr-id }) err-not-found))
      (current-scenario-count (get scenario-count pr))
      (new-scenario-id (+ current-scenario-count u1))
      (base-anxiety (calculate-base-anxiety (get lines-changed pr) (get is-typo-fix pr)))
      (amplified-anxiety (amplify-dread base-anxiety severity-level))
      (emotional-damage (calculate-emotional-damage severity-level (get lines-changed pr)))
      (stats (unwrap! (map-get? dread-statistics { pr-id: pr-id }) err-not-found))
    )
    (asserts! (is-eq (get contributor pr) tx-sender) err-unauthorized)
    (asserts! (not (get is-resolved pr)) err-already-resolved)
    (asserts! (< current-scenario-count max-scenarios-per-pr) err-scenario-limit-reached)
    (asserts! (and (>= severity-level severity-mild) (<= severity-level severity-existential)) err-invalid-input)
    
    (map-set catastrophic-scenarios
      { pr-id: pr-id, scenario-id: new-scenario-id }
      {
        severity-level: severity-level,
        anxiety-impact: amplified-anxiety,
        likelihood-perception: (* severity-level u20),
        scenario-type: scenario-type,
        dread-multiplier: (+ u1 severity-level),
        time-spent-worrying: (* severity-level u5),
        generated-at: burn-block-height
      }
    )
    
    (map-set pull-requests
      { pr-id: pr-id }
      (merge pr {
        scenario-count: new-scenario-id,
        total-anxiety-score: (+ (get total-anxiety-score pr) amplified-anxiety),
        last-scenario-at: burn-block-height
      })
    )
    
    (map-set dread-statistics
      { pr-id: pr-id }
      (merge stats {
        worst-case-scenarios: (+ (get worst-case-scenarios stats) u1),
        total-time-overthinking: (+ (get total-time-overthinking stats) (* severity-level u5))
      })
    )
    
    (if (>= severity-level severity-catastrophic)
      (var-set catastrophe-count (+ (var-get catastrophe-count) u1))
      true
    )
    
    (var-set total-scenarios-generated (+ (var-get total-scenarios-generated) u1))
    (var-set global-dread-level (+ (var-get global-dread-level) amplified-anxiety))
    (update-contributor-profile tx-sender amplified-anxiety false)
    (ok new-scenario-id)
  )
)

(define-public (add-response-prediction (pr-id uint) (predicted-response (string-ascii 100)) (emotional-damage uint))
  (let
    (
      (pr (unwrap! (map-get? pull-requests { pr-id: pr-id }) err-not-found))
      (prediction-id (+ (get scenario-count pr) u1))
    )
    (asserts! (is-eq (get contributor pr) tx-sender) err-unauthorized)
    (asserts! (not (get is-resolved pr)) err-already-resolved)
    
    (map-set response-predictions
      { pr-id: pr-id, prediction-id: prediction-id }
      {
        predicted-response: predicted-response,
        emotional-damage: emotional-damage,
        probability-overestimation: (+ u50 (* emotional-damage u2)),
        reality-distortion-factor: (/ emotional-damage u10)
      }
    )
    (ok prediction-id)
  )
)

(define-public (resolve-pull-request (pr-id uint))
  (let
    (
      (pr (unwrap! (map-get? pull-requests { pr-id: pr-id }) err-not-found))
    )
    (asserts! (is-eq (get contributor pr) tx-sender) err-unauthorized)
    (asserts! (not (get is-resolved pr)) err-already-resolved)
    
    (map-set pull-requests
      { pr-id: pr-id }
      (merge pr { is-resolved: true })
    )
    
    (update-contributor-profile tx-sender (get total-anxiety-score pr) true)
    (ok true)
  )
)

(define-public (increment-imposter-syndrome-triggers (pr-id uint))
  (let
    (
      (pr (unwrap! (map-get? pull-requests { pr-id: pr-id }) err-not-found))
      (stats (unwrap! (map-get? dread-statistics { pr-id: pr-id }) err-not-found))
    )
    (asserts! (is-eq (get contributor pr) tx-sender) err-unauthorized)
    
    (map-set dread-statistics
      { pr-id: pr-id }
      (merge stats { imposter-syndrome-triggers: (+ (get imposter-syndrome-triggers stats) u1) })
    )
    (ok (+ (get imposter-syndrome-triggers stats) u1))
  )
)

(define-public (increment-career-ending-fears (pr-id uint))
  (let
    (
      (pr (unwrap! (map-get? pull-requests { pr-id: pr-id }) err-not-found))
      (stats (unwrap! (map-get? dread-statistics { pr-id: pr-id }) err-not-found))
    )
    (asserts! (is-eq (get contributor pr) tx-sender) err-unauthorized)
    
    (map-set dread-statistics
      { pr-id: pr-id }
      (merge stats { career-ending-fears: (+ (get career-ending-fears stats) u1) })
    )
    (ok (+ (get career-ending-fears stats) u1))
  )
)

;; Read-Only Functions
(define-read-only (get-pull-request (pr-id uint))
  (ok (map-get? pull-requests { pr-id: pr-id }))
)

(define-read-only (get-scenario (pr-id uint) (scenario-id uint))
  (ok (map-get? catastrophic-scenarios { pr-id: pr-id, scenario-id: scenario-id }))
)

(define-read-only (get-contributor-profile (contributor principal))
  (ok (map-get? contributor-anxiety-profile { contributor: contributor }))
)

(define-read-only (get-dread-statistics (pr-id uint))
  (ok (map-get? dread-statistics { pr-id: pr-id }))
)

(define-read-only (get-response-prediction (pr-id uint) (prediction-id uint))
  (ok (map-get? response-predictions { pr-id: pr-id, prediction-id: prediction-id }))
)

(define-read-only (get-total-pull-requests)
  (ok (var-get total-pull-requests))
)

(define-read-only (get-total-scenarios)
  (ok (var-get total-scenarios-generated))
)

(define-read-only (get-global-dread-level)
  (ok (var-get global-dread-level))
)

(define-read-only (get-catastrophe-count)
  (ok (var-get catastrophe-count))
)

(define-read-only (is-anxiety-critical (pr-id uint))
  (let
    (
      (pr (unwrap! (map-get? pull-requests { pr-id: pr-id }) err-not-found))
    )
    (ok (is-critical-anxiety (get total-anxiety-score pr)))
  )
)
