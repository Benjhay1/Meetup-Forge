;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u800))
(define-constant err-not-found (err u801))
(define-constant err-event-full (err u802))
(define-constant err-already-registered (err u803))
(define-constant err-not-registered (err u804))
(define-constant err-event-cancelled (err u805))
(define-constant err-event-ended (err u806))
(define-constant err-invalid-parameters (err u807))
(define-constant err-already-checked-in (err u808))

;; Data Variables
(define-data-var event-nonce uint u0)

;; Event Status
(define-constant status-upcoming u1)
(define-constant status-ongoing u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Maps
(define-map events
    uint
    {
        organizer: principal,
        title: (string-ascii 64),
        description: (string-ascii 256),
        location: (string-ascii 96),
        start-time: uint,
        end-time: uint,
        max-capacity: uint,
        current-attendees: uint,
        checked-in-count: uint,
        status: uint,
        requires-approval: bool,
        is-public: bool
    }
)

(define-map registrations
    { event-id: uint, attendee: principal }
    {
        registered-at: uint,
        approved: bool,
        checked-in: bool,
        check-in-time: (optional uint)
    }
)

(define-map event-attendees
    uint
    (list 200 principal)
)

(define-map attendee-events
    principal
    (list 50 uint)
)

(define-map event-organizers
    principal
    (list 30 uint)
)

;; Private Functions
(define-private (is-event-active (event-id uint))
    (match (map-get? events event-id)
        event (and (not (is-eq (get status event) status-cancelled))
                   (< stacks-block-height (get end-time event)))
        false
    )
)

;; Public Functions
(define-public (create-event
    (title (string-ascii 64))
    (description (string-ascii 256))
    (location (string-ascii 96))
    (start-time uint)
    (end-time uint)
    (max-capacity uint)
    (requires-approval bool)
    (is-public bool)
)
    (let
        (
            (event-id (var-get event-nonce))
            (organizer-events (default-to (list) (map-get? event-organizers tx-sender)))
        )
        (asserts! (> max-capacity u0) err-invalid-parameters)
        (asserts! (> start-time stacks-block-height) err-invalid-parameters)
        (asserts! (> end-time start-time) err-invalid-parameters)
        
        (map-set events event-id
            {
                organizer: tx-sender,
                title: title,
                description: description,
                location: location,
                start-time: start-time,
                end-time: end-time,
                max-capacity: max-capacity,
                current-attendees: u0,
                checked-in-count: u0,
                status: status-upcoming,
                requires-approval: requires-approval,
                is-public: is-public
            }
        )
        
        (map-set event-organizers tx-sender (unwrap-panic (as-max-len? (append organizer-events event-id) u30)))
        (var-set event-nonce (+ event-id u1))
        (ok event-id)
    )
)

(define-public (register-for-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
            (registration-key { event-id: event-id, attendee: tx-sender })
            (attendee-list (default-to (list) (map-get? event-attendees event-id)))
            (user-events (default-to (list) (map-get? attendee-events tx-sender)))
        )
        (asserts! (is-event-active event-id) err-event-ended)
        (asserts! (get is-public event) err-owner-only)
        (asserts! (is-none (map-get? registrations registration-key)) err-already-registered)
        (asserts! (< (get current-attendees event) (get max-capacity event)) err-event-full)
        
        (map-set registrations registration-key
            {
                registered-at: stacks-block-height,
                approved: (not (get requires-approval event)),
                checked-in: false,
                check-in-time: none
            }
        )
        
        (map-set events event-id 
            (merge event { current-attendees: (+ (get current-attendees event) u1) })
        )
        
        (map-set event-attendees event-id (unwrap-panic (as-max-len? (append attendee-list tx-sender) u200)))
        (map-set attendee-events tx-sender (unwrap-panic (as-max-len? (append user-events event-id) u50)))
        (ok true)
    )
)

(define-public (approve-attendee (event-id uint) (attendee principal))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
            (registration-key { event-id: event-id, attendee: attendee })
            (registration (unwrap! (map-get? registrations registration-key) err-not-registered))
        )
        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)
        (asserts! (get requires-approval event) err-invalid-parameters)
        
        (map-set registrations registration-key (merge registration { approved: true }))
        (ok true)
    )
)

(define-public (check-in (event-id uint) (attendee principal))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
            (registration-key { event-id: event-id, attendee: attendee })
            (registration (unwrap! (map-get? registrations registration-key) err-not-registered))
        )
        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)
        (asserts! (get approved registration) err-owner-only)
        (asserts! (not (get checked-in registration)) err-already-checked-in)
        (asserts! (is-event-active event-id) err-event-ended)
        
        (map-set registrations registration-key 
            (merge registration { checked-in: true, check-in-time: (some stacks-block-height) })
        )
        
        (map-set events event-id
            (merge event { checked-in-count: (+ (get checked-in-count event) u1) })
        )
        (ok true)
    )
)

(define-public (cancel-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)
        (asserts! (not (is-eq (get status event) status-cancelled)) err-event-cancelled)
        
        (map-set events event-id (merge event { status: status-cancelled }))
        (ok true)
    )
)

(define-public (update-event-status (event-id uint) (new-status uint))
    (let
        (
            (event (unwrap! (map-get? events event-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get organizer event)) err-owner-only)
        
        (map-set events event-id (merge event { status: new-status }))
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-event-info (event-id uint))
    (map-get? events event-id)
)

(define-read-only (get-registration-info (event-id uint) (attendee principal))
    (map-get? registrations { event-id: event-id, attendee: attendee })
)

(define-read-only (get-event-attendees (event-id uint))
    (map-get? event-attendees event-id)
)

(define-read-only (get-attendee-events (attendee principal))
    (map-get? attendee-events attendee)
)

(define-read-only (get-organizer-events (organizer principal))
    (map-get? event-organizers organizer)
)

(define-read-only (is-attendee-registered (event-id uint) (attendee principal))
    (is-some (map-get? registrations { event-id: event-id, attendee: attendee }))
)

(define-read-only (get-available-spots (event-id uint))
    (match (map-get? events event-id)
        event (ok (- (get max-capacity event) (get current-attendees event)))
        (err err-not-found)
    )
)

(define-read-only (get-attendance-rate (event-id uint))
    (match (map-get? events event-id)
        event 
            (if (> (get current-attendees event) u0)
                (ok (/ (* (get checked-in-count event) u100) (get current-attendees event)))
                (ok u0)
            )
        (err err-not-found)
    )
)
