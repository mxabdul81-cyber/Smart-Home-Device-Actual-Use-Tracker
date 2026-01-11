;; title: app-vs-physical-button-laziness-tipping-point
;; version: 1.0.0
;; summary: Compare app-based vs physical-button smart-home interactions.
;; description:
;;   This contract logs how often users control devices from a smart-home app
;;   versus pressing a physical switch or button. It stores per-user counters
;;   and global totals so that applications can derive a simple "laziness" or
;;   "tipping point" score where walking to the switch becomes easier than
;;   opening the app.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DATA DEFINITIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Per-user interaction counters.
(define-map user-interactions
  { user: principal }
  {
    app-count: uint,
    physical-count: uint
  }
)

;; Global counters for all interactions across all users.
(define-data-var total-app-interactions uint u0)
(define-data-var total-physical-interactions uint u0)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PRIVATE HELPERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (get-or-default-interactions (user principal))
  (match (map-get? user-interactions { user: user })
    interactions interactions
    {
      app-count: u0,
      physical-count: u0
    }
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PUBLIC FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Record a single app-based interaction for the caller.
;; Returns the new per-user app interaction count.
(define-public (record-app-use)
  (let
    (
      (current (get-or-default-interactions tx-sender))
      (new-app-count (+ (get app-count current) u1))
    )
    (begin
      (map-set user-interactions
        { user: tx-sender }
        {
          app-count: new-app-count,
          physical-count: (get physical-count current)
        }
      )
      (var-set total-app-interactions
        (+ (var-get total-app-interactions) u1)
      )
      (ok new-app-count)
    )
  )
)

;; Record a single physical-button interaction for the caller.
;; Returns the new per-user physical interaction count.
(define-public (record-physical-use)
  (let
    (
      (current (get-or-default-interactions tx-sender))
      (new-physical-count (+ (get physical-count current) u1))
    )
    (begin
      (map-set user-interactions
        { user: tx-sender }
        {
          app-count: (get app-count current),
          physical-count: new-physical-count
        }
      )
      (var-set total-physical-interactions
        (+ (var-get total-physical-interactions) u1)
      )
      (ok new-physical-count)
    )
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; READ-ONLY FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Get the interaction counts for the caller.
(define-read-only (get-my-interactions)
  (map-get? user-interactions { user: tx-sender })
)

;; Get the interaction counts for an arbitrary user.
(define-read-only (get-user-interactions (user principal))
  (map-get? user-interactions { user: user })
)

;; Get global totals across all users.
(define-read-only (get-global-interactions)
  {
    total-app: (var-get total-app-interactions),
    total-physical: (var-get total-physical-interactions)
  }
)

;; Compute a simple per-user laziness score.
;; The score is defined as:
;;   app-count * u100 / (app-count + physical-count)
;; and is only present if the user has at least one recorded interaction.
(define-read-only (get-user-laziness-score (user principal))
  (match (map-get? user-interactions { user: user })
    interactions
    (let
      (
        (app (get app-count interactions))
        (physical (get physical-count interactions))
        (total (+ app physical))
      )
      (if (is-eq total u0)
          none
          (some (/ (* app u100) total))
      )
    )
    none
  )
)

;; Returns a tuple describing whether the user appears to favor app usage
;; or physical buttons, based on raw counts.
(define-read-only (get-user-tipping-preference (user principal))
  (match (get-user-interactions user)
    interactions
    (let
      (
        (app (get app-count interactions))
        (physical (get physical-count interactions))
      )
      {
        favors-app?: (> app physical),
        favors-physical?: (> physical app),
        app-count: app,
        physical-count: physical
      }
    )
    {
      favors-app?: false,
      favors-physical?: false,
      app-count: u0,
      physical-count: u0
    }
  )
)
