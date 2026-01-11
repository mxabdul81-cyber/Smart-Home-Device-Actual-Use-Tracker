;; title: voice-command-frustration-threshold
;; version: 1.0.0
;; summary: Track how many times a user repeats a voice command before giving up.
;; description: 
;;   This contract models frustration sessions for voice-based smart-home devices.
;;   Each session records the number of repeated commands like "Alexa, ALEXA, ALEXA" 
;;   that a user makes before stopping. It stores per-user statistics as well as
;;   global aggregates so that applications can compare automation expectations
;;   with actual behavior.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DATA DEFINITIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; A row describing the currently active frustration session for a user.
;; If `active` is false, the row can be treated as not having an open session.
(define-map user-current-session
  { user: principal }
  {
    active: bool,
    repeats: uint
  }
)

;; Aggregated statistics for a given user.
;; - last-threshold: the most recent completed session's repeat count
;; - session-count: how many sessions the user has completed
;; - total-threshold: sum of all thresholds across the user's sessions
(define-map user-stats
  { user: principal }
  {
    last-threshold: (optional uint),
    session-count: uint,
    total-threshold: uint
  }
)

;; Global counters across all users.
(define-data-var total-sessions uint u0)
(define-data-var total-threshold-sum uint u0)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PRIVATE HELPERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (get-or-default-current (user principal))
  (match (map-get? user-current-session { user: user })
    current current
    { active: false, repeats: u0 }
  )
)

(define-private (get-or-default-stats (user principal))
  (match (map-get? user-stats { user: user })
    stats stats
    {
      last-threshold: none,
      session-count: u0,
      total-threshold: u0
    }
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PUBLIC FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Start a new frustration session for the caller.
;; If a previous session exists (active or not), it is overwritten.
(define-public (start-session)
  (begin
    (map-set user-current-session
      { user: tx-sender }
      { active: true, repeats: u0 }
    )
    (ok true)
  )
)

;; Increment the current session's repeat counter.
;; Returns the new repeat count or error u100 if no active session.
(define-public (increment-repeat)
  (let
    (
      (current (get-or-default-current tx-sender))
    )
    (if (is-eq (get active current) true)
        (let
          (
            (new-repeats (+ (get repeats current) u1))
          )
          (begin
            (map-set user-current-session
              { user: tx-sender }
              { active: true, repeats: new-repeats }
            )
            (ok new-repeats)
          )
        )
        (err u100) ;; no-active-session
    )
  )
)

;; End the current session and record the final threshold.
;; Returns the final repeat count or error u101 if there is no active session.
(define-public (end-session)
  (let
    (
      (current (get-or-default-current tx-sender))
    )
    (if (is-eq (get active current) true)
        (let
          (
            (threshold (get repeats current))
            (stats (get-or-default-stats tx-sender))
          )
          (begin
            ;; clear the active session
            (map-set user-current-session
              { user: tx-sender }
              { active: false, repeats: u0 }
            )

            ;; update user stats
            (map-set user-stats
              { user: tx-sender }
              {
                last-threshold: (some threshold),
                session-count: (+ (get session-count stats) u1),
                total-threshold: (+ (get total-threshold stats) threshold)
              }
            )

            ;; update global totals
            (var-set total-sessions (+ (var-get total-sessions) u1))
            (var-set total-threshold-sum
              (+ (var-get total-threshold-sum) threshold)
            )

            (ok threshold)
          )
        )
        (err u101) ;; no-active-session-to-end
    )
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; READ-ONLY FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Get the caller's current session, if any.
(define-read-only (get-my-current-session)
  (map-get? user-current-session { user: tx-sender })
)

;; Get any principal's current session information.
(define-read-only (get-current-session (user principal))
  (map-get? user-current-session { user: user })
)

;; Get aggregate stats for a given user.
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get global aggregate stats.
(define-read-only (get-global-stats)
  {
    total-sessions: (var-get total-sessions),
    total-threshold-sum: (var-get total-threshold-sum)
  }
)

;; Get the most recent frustration threshold for a user.
(define-read-only (get-last-threshold (user principal))
  (match (map-get? user-stats { user: user })
    stats (get last-threshold stats)
    none
  )
)

;; Compute the average threshold for a given user, if they have any sessions.
;; The average is a floor division of total-threshold / session-count.
(define-read-only (get-user-average-threshold (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (let
      (
        (count (get session-count stats))
        (total (get total-threshold stats))
      )
      (if (is-eq count u0)
          none
          (some (/ total count))
      )
    )
    none
  )
)

;; Compute the global average frustration threshold across all users.
(define-read-only (get-global-average-threshold)
  (let
    (
      (count (var-get total-sessions))
      (total (var-get total-threshold-sum))
    )
    (if (is-eq count u0)
        none
        (some (/ total count))
    )
  )
)
