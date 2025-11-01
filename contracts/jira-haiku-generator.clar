;; Jira Haiku Generator
;; Transforms sprint updates into beautiful 5-7-5 haiku poetry with burndown emojis

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-HAIKU (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))

;; Data Variables
(define-data-var haiku-counter uint u0)
(define-data-var total-sprints uint u0)

;; Data Maps
(define-map haikus
  uint
  {
    author: principal,
    sprint-update: (string-ascii 256),
    haiku-line-one: (string-ascii 128),
    haiku-line-two: (string-ascii 128),
    haiku-line-three: (string-ascii 128),
    burndown-emoji: (string-ascii 16),
    progress: uint,
    total-points: uint,
    timestamp: uint,
    sprint-number: uint
  }
)

(define-map user-haikus
  principal
  (list 100 uint)
)

(define-map sprint-haikus
  uint
  (list 50 uint)
)

;; Private Functions

(define-private (calculate-burndown-emoji (progress uint) (total uint))
  (let
    (
      (percentage (/ (* progress u100) total))
    )
    (if (>= percentage u90)
      "fire"
      (if (>= percentage u70)
        "chart-up"
        (if (>= percentage u50)
          "chart"
          (if (>= percentage u30)
            "hourglass"
            "snail"
          )
        )
      )
    )
  )
)

(define-private (generate-haiku-from-update (update (string-ascii 256)) (progress uint))
  (let
    (
      (percentage (if (> progress u0) (/ progress u10) u0))
    )
    (if (< progress u30)
      {
        line-one: "Sprint just began now",
        line-two: "Stories waiting to be done",
        line-three: "Fresh start energy"
      }
      (if (< progress u70)
        {
          line-one: "Progress moves forward",
          line-two: "Blockers emerge in our path",
          line-three: "Team adapts and flows"
        }
        {
          line-one: "Sprint nears completion",
          line-two: "Burndown chart shows success",
          line-three: "Victory is near"
        }
      )
    )
  )
)

;; Public Functions

(define-public (submit-sprint-update (update (string-ascii 256)) (progress uint) (total-points uint) (sprint-number uint))
  (let
    (
      (haiku-id (+ (var-get haiku-counter) u1))
      (haiku-data (generate-haiku-from-update update (/ (* progress u100) total-points)))
      (emoji (calculate-burndown-emoji progress total-points))
      (user-list (default-to (list) (map-get? user-haikus tx-sender)))
      (sprint-list (default-to (list) (map-get? sprint-haikus sprint-number)))
    )
    (asserts! (> total-points u0) ERR-INVALID-INPUT)
    (asserts! (<= progress total-points) ERR-INVALID-INPUT)
    (asserts! (> sprint-number u0) ERR-INVALID-INPUT)
    
    (map-set haikus haiku-id
      {
        author: tx-sender,
        sprint-update: update,
        haiku-line-one: (get line-one haiku-data),
        haiku-line-two: (get line-two haiku-data),
        haiku-line-three: (get line-three haiku-data),
        burndown-emoji: emoji,
        progress: progress,
        total-points: total-points,
        timestamp: stacks-block-height,
        sprint-number: sprint-number
      }
    )
    
    (map-set user-haikus tx-sender (unwrap-panic (as-max-len? (append user-list haiku-id) u100)))
    (map-set sprint-haikus sprint-number (unwrap-panic (as-max-len? (append sprint-list haiku-id) u50)))
    
    (var-set haiku-counter haiku-id)
    (var-set total-sprints (+ (var-get total-sprints) u1))
    
    (ok haiku-id)
  )
)

(define-public (update-sprint-progress (haiku-id uint) (new-progress uint))
  (let
    (
      (haiku (unwrap! (map-get? haikus haiku-id) ERR-NOT-FOUND))
      (total (get total-points haiku))
      (new-emoji (calculate-burndown-emoji new-progress total))
      (new-haiku-data (generate-haiku-from-update (get sprint-update haiku) (/ (* new-progress u100) total)))
    )
    (asserts! (is-eq tx-sender (get author haiku)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-progress total) ERR-INVALID-INPUT)
    
    (map-set haikus haiku-id
      (merge haiku {
        progress: new-progress,
        burndown-emoji: new-emoji,
        haiku-line-one: (get line-one new-haiku-data),
        haiku-line-two: (get line-two new-haiku-data),
        haiku-line-three: (get line-three new-haiku-data),
        timestamp: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-haiku (haiku-id uint))
  (ok (map-get? haikus haiku-id))
)

(define-read-only (get-user-haikus (user principal))
  (ok (map-get? user-haikus user))
)

(define-read-only (get-sprint-haikus (sprint-number uint))
  (ok (map-get? sprint-haikus sprint-number))
)

(define-read-only (get-haiku-counter)
  (ok (var-get haiku-counter))
)

(define-read-only (get-total-sprints)
  (ok (var-get total-sprints))
)

(define-read-only (get-haiku-with-details (haiku-id uint))
  (match (map-get? haikus haiku-id)
    haiku-data
      (ok {
        id: haiku-id,
        author: (get author haiku-data),
        haiku: {
          line-one: (get haiku-line-one haiku-data),
          line-two: (get haiku-line-two haiku-data),
          line-three: (get haiku-line-three haiku-data)
        },
        emoji: (get burndown-emoji haiku-data),
        progress-percentage: (/ (* (get progress haiku-data) u100) (get total-points haiku-data)),
        sprint: (get sprint-number haiku-data),
        created: (get timestamp haiku-data)
      })
    ERR-NOT-FOUND
  )
)

(define-read-only (calculate-team-velocity (sprint-number uint))
  (match (map-get? sprint-haikus sprint-number)
    haiku-list
      (ok (len haiku-list))
    (ok u0)
  )
)

;; title: jira-haiku-generator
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

