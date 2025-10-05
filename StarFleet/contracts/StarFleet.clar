;; StarFleet Academy - Cadet Training & Mentorship Protocol
;; Manage training programs and mentor-cadet relationships

;; Error codes
(define-constant ERR-NOT-INSTRUCTOR (err u200))
(define-constant ERR-PROGRAM-EXISTS (err u201))
(define-constant ERR-PROGRAM-NOT-FOUND (err u202))
(define-constant ERR-INVALID-CADET (err u203))
(define-constant ERR-TRAINING-SEALED (err u204))
(define-constant ERR-INVALID-SUPERVISOR (err u205))
(define-constant ERR-INVALID-SPECIALTY (err u206))
(define-constant ERR-INVALID-RANK (err u207))

;; Constants
(define-constant VALID-SPECIALTIES (list "ENGINEERING" "MEDICAL" "TACTICAL" "SCIENCE" "COMMAND"))
(define-constant MAX-RANK u100)
(define-constant MIN-RANK u1)

;; Data structures
(define-map training-programs
    principal
    {
        active: bool,
        supervisor: principal,
        last-update: uint,
        sealed: bool,
        total-rank: uint
    }
)

(define-map cadet-assignments
    { instructor: principal, cadet: principal }
    {
        rank-points: uint,
        specialty: (string-ascii 11),
        mission-log: (optional (string-utf8 256))
    }
)

(define-map instructor-status
    principal
    {
        last-training-session: uint,
        session-duration: uint
    }
)

;; Data variables
(define-data-var academy-director principal tx-sender)
(define-data-var min-session-duration uint u2592000)

;; Validation helpers
(define-private (valid-specialty (spec (string-ascii 11)))
    (is-some (index-of VALID-SPECIALTIES spec))
)

(define-private (valid-rank (rank uint))
    (and (>= rank MIN-RANK) (<= rank MAX-RANK))
)

(define-private (sanitize-rank (rank uint))
    (if (valid-rank rank) rank MIN-RANK)
)

;; Public functions
(define-public (launch-program (supervisor principal))
    (let ((instructor tx-sender))
        (asserts! (not (is-eq supervisor instructor)) ERR-INVALID-SUPERVISOR)
        (asserts! (is-none (map-get? training-programs instructor)) ERR-PROGRAM-EXISTS)
        (ok (map-set training-programs instructor
            {
                active: true,
                supervisor: supervisor,
                last-update: block-height,
                sealed: false,
                total-rank: u0
            }
        ))
    )
)

(define-public (assign-cadet (cadet principal) (rank uint) (specialty (string-ascii 11)) (log (optional (string-utf8 256))))
    (let
        (
            (instructor tx-sender)
            (program (unwrap! (map-get? training-programs instructor) ERR-PROGRAM-NOT-FOUND))
            (current-data (map-get? cadet-assignments { instructor: instructor, cadet: cadet }))
            (current-rank (default-to u0 (get rank-points current-data)))
            (clean-rank (sanitize-rank rank))
        )
        (asserts! (not (is-eq cadet instructor)) ERR-INVALID-CADET)
        (asserts! (not (get sealed program)) ERR-TRAINING-SEALED)
        (asserts! (valid-specialty specialty) ERR-INVALID-SPECIALTY)
        (asserts! (<= (- (+ (get total-rank program) clean-rank) current-rank) MAX-RANK) ERR-INVALID-RANK)
        
        (map-set training-programs instructor
            (merge program { 
                total-rank: (- (+ (get total-rank program) clean-rank) current-rank),
                last-update: block-height
            })
        )
        
        (ok (map-set cadet-assignments { instructor: instructor, cadet: cadet }
            { rank-points: clean-rank, specialty: specialty, mission-log: log }
        ))
    )
)

(define-public (training-session (duration (optional uint)))
    (let
        (
            (instructor tx-sender)
            (session-time (default-to (var-get min-session-duration) duration))
        )
        (ok (map-set instructor-status instructor
            { last-training-session: block-height, session-duration: session-time }
        ))
    )
)

(define-public (graduate-program (instructor principal))
    (let
        (
            (supervisor tx-sender)
            (program (unwrap! (map-get? training-programs instructor) ERR-PROGRAM-NOT-FOUND))
        )
        (asserts! (is-eq supervisor (get supervisor program)) ERR-NOT-INSTRUCTOR)
        (asserts! (not (get sealed program)) ERR-TRAINING-SEALED)
        
        (ok (map-set training-programs instructor
            (merge program { sealed: true, active: false, last-update: block-height })
        ))
    )
)

;; Read-only functions
(define-read-only (get-program (instructor principal))
    (map-get? training-programs instructor)
)

(define-read-only (get-cadet (instructor principal) (cadet principal))
    (map-get? cadet-assignments { instructor: instructor, cadet: cadet })
)

(define-read-only (is-program-active (instructor principal))
    (match (map-get? training-programs instructor)
        program (and (get active program) (not (get sealed program)))
        false
    )
)