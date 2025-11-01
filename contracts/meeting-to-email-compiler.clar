;; Meeting-to-Email Compiler
;; Detects meetings that could have been emails and drafts the email anyway

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-INVALID-INPUT (err u202))
(define-constant ERR-MEETING-NECESSARY (err u203))
(define-constant ERR-ALREADY-PROCESSED (err u204))

;; Thresholds for email conversion
(define-constant MAX-EMAIL-DURATION u30) ;; 30 minutes
(define-constant MIN-PARTICIPANTS u2)
(define-constant MAX-EMAIL-PARTICIPANTS u5)

;; Data Variables
(define-data-var meeting-counter uint u0)
(define-data-var email-counter uint u0)
(define-data-var total-time-saved uint u0)

;; Data Maps
(define-map meetings
  uint
  {
    organizer: principal,
    title: (string-ascii 128),
    duration: uint,
    participants: uint,
    content: (string-ascii 512),
    could-be-email: bool,
    email-score: uint,
    timestamp: uint,
    processed: bool
  }
)

(define-map emails
  uint
  {
    meeting-id: uint,
    sender: principal,
    subject: (string-ascii 128),
    body: (string-ascii 512),
    recipients: uint,
    time-saved: uint,
    timestamp: uint
  }
)

(define-map user-meetings
  principal
  (list 100 uint)
)

(define-map user-emails
  principal
  (list 100 uint)
)

;; Private Functions

(define-private (calculate-email-score (duration uint) (participants uint) (content-length uint))
  (let
    (
      (duration-score (if (<= duration MAX-EMAIL-DURATION) u40 u0))
      (participant-score (if (<= participants MAX-EMAIL-PARTICIPANTS) u30 u0))
      (content-score (if (<= content-length u200) u30 u0))
    )
    (+ (+ duration-score participant-score) content-score)
  )
)

(define-private (should-be-email (score uint))
  (>= score u60)
)

(define-private (generate-email-subject (meeting-title (string-ascii 128)))
  meeting-title
)

(define-private (generate-email-body (meeting-content (string-ascii 512)) (duration uint))
  (if (< duration u15)
    "Quick update: Status sync completed. All updates documented below. No follow-up meeting required."
    (if (< duration u30)
      "Team update: Following our discussion points. Review attached details and respond with questions."
      "Detailed summary: Meeting highlights and action items enclosed. Please review and confirm understanding."
    )
  )
)

(define-private (calculate-time-saved (duration uint) (participants uint))
  (* duration participants)
)

;; Public Functions

(define-public (analyze-meeting 
    (title (string-ascii 128))
    (duration uint)
    (participants uint)
    (content (string-ascii 512))
  )
  (let
    (
      (meeting-id (+ (var-get meeting-counter) u1))
      (content-length (len content))
      (email-score (calculate-email-score duration participants content-length))
      (is-email (should-be-email email-score))
      (user-list (default-to (list) (map-get? user-meetings tx-sender)))
    )
    (asserts! (> duration u0) ERR-INVALID-INPUT)
    (asserts! (>= participants MIN-PARTICIPANTS) ERR-INVALID-INPUT)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    
    (map-set meetings meeting-id
      {
        organizer: tx-sender,
        title: title,
        duration: duration,
        participants: participants,
        content: content,
        could-be-email: is-email,
        email-score: email-score,
        timestamp: stacks-block-height,
        processed: false
      }
    )
    
    (map-set user-meetings tx-sender (unwrap-panic (as-max-len? (append user-list meeting-id) u100)))
    (var-set meeting-counter meeting-id)
    
    (ok {
      meeting-id: meeting-id,
      could-be-email: is-email,
      email-score: email-score
    })
  )
)

(define-public (compile-to-email (meeting-id uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings meeting-id) ERR-NOT-FOUND))
      (email-id (+ (var-get email-counter) u1))
      (time-saved (calculate-time-saved (get duration meeting) (get participants meeting)))
      (user-list (default-to (list) (map-get? user-emails tx-sender)))
    )
    (asserts! (is-eq tx-sender (get organizer meeting)) ERR-NOT-AUTHORIZED)
    (asserts! (get could-be-email meeting) ERR-MEETING-NECESSARY)
    (asserts! (not (get processed meeting)) ERR-ALREADY-PROCESSED)
    
    (map-set emails email-id
      {
        meeting-id: meeting-id,
        sender: tx-sender,
        subject: (generate-email-subject (get title meeting)),
        body: (generate-email-body (get content meeting) (get duration meeting)),
        recipients: (get participants meeting),
        time-saved: time-saved,
        timestamp: stacks-block-height
      }
    )
    
    (map-set meetings meeting-id
      (merge meeting { processed: true })
    )
    
    (map-set user-emails tx-sender (unwrap-panic (as-max-len? (append user-list email-id) u100)))
    (var-set email-counter email-id)
    (var-set total-time-saved (+ (var-get total-time-saved) time-saved))
    
    (ok {
      email-id: email-id,
      time-saved: time-saved
    })
  )
)

(define-public (mark-meeting-necessary (meeting-id uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings meeting-id) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get organizer meeting)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get processed meeting)) ERR-ALREADY-PROCESSED)
    
    (map-set meetings meeting-id
      (merge meeting { 
        could-be-email: false,
        processed: true
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-meeting (meeting-id uint))
  (ok (map-get? meetings meeting-id))
)

(define-read-only (get-email (email-id uint))
  (ok (map-get? emails email-id))
)

(define-read-only (get-user-meetings (user principal))
  (ok (map-get? user-meetings user))
)

(define-read-only (get-user-emails (user principal))
  (ok (map-get? user-emails user))
)

(define-read-only (get-meeting-counter)
  (ok (var-get meeting-counter))
)

(define-read-only (get-email-counter)
  (ok (var-get email-counter))
)

(define-read-only (get-total-time-saved)
  (ok (var-get total-time-saved))
)

(define-read-only (get-meeting-analysis (meeting-id uint))
  (match (map-get? meetings meeting-id)
    meeting-data
      (ok {
        id: meeting-id,
        title: (get title meeting-data),
        recommendation: (if (get could-be-email meeting-data)
          "This meeting could be an email"
          "This meeting appears necessary"
        ),
        email-score: (get email-score meeting-data),
        potential-time-saved: (calculate-time-saved 
          (get duration meeting-data) 
          (get participants meeting-data)
        ),
        processed: (get processed meeting-data)
      })
    ERR-NOT-FOUND
  )
)

(define-read-only (get-efficiency-report (user principal))
  (let
    (
      (user-meeting-list (default-to (list) (map-get? user-meetings user)))
      (user-email-list (default-to (list) (map-get? user-emails user)))
    )
    (ok {
      total-meetings: (len user-meeting-list),
      converted-to-emails: (len user-email-list),
      conversion-rate: (if (> (len user-meeting-list) u0)
        (/ (* (len user-email-list) u100) (len user-meeting-list))
        u0
      )
    })
  )
)

(define-read-only (check-if-email-worthy 
    (duration uint) 
    (participants uint) 
    (content-length uint)
  )
  (let
    (
      (score (calculate-email-score duration participants content-length))
    )
    (ok {
      score: score,
      should-be-email: (should-be-email score),
      recommendation: (if (should-be-email score)
        "Consider sending an email instead"
        "Meeting format recommended"
      )
    })
  )
)

;; title: meeting-to-email-compiler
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

