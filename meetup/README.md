# Gathering Planner

A Clarity smart contract for decentralized event organization with RSVP management, attendance tracking, and organizer tools for seamless event coordination.

## Overview

Gathering Planner enables anyone to create and manage events on-chain with transparent RSVP tracking, capacity management, approval workflows, and verified attendance records. Perfect for meetups, conferences, workshops, and community gatherings.

## Features

- **Event Creation**: Organizers create events with full details and capacity limits
- **RSVP Management**: Automated registration with capacity enforcement
- **Approval Workflow**: Optional attendee approval for exclusive events
- **Check-In System**: On-site verification and attendance tracking
- **Capacity Control**: Automatic registration closure when full
- **Event Status Tracking**: Upcoming, Ongoing, Completed, Cancelled states
- **Public/Private Events**: Control event visibility and registration
- **Attendance Analytics**: Real-time attendance rates and check-in counts
- **Multi-Event Management**: Organize up to 30 events, attend up to 50

## Use Cases

- **Tech Meetups**: Developer groups, hackathons, coding workshops
- **Conferences**: Multi-session events with capacity management
- **Workshops**: Hands-on training sessions with limited seats
- **Networking Events**: Professional gatherings with RSVP tracking
- **Community Events**: Neighborhood meetings, town halls
- **Corporate Events**: Team building, all-hands meetings
- **Academic Events**: Lectures, seminars, study groups
- **Social Gatherings**: Parties, celebrations with guest lists

## Event Lifecycle

```
1. UPCOMING (u1) → Event created, accepting RSVPs
           ↓
2. ONGOING (u2) → Event started, check-ins active
           ↓
3. COMPLETED (u3) → Event finished, attendance recorded
           ↓
   OR
           ↓
4. CANCELLED (u4) → Event cancelled by organizer
```

## Contract Functions

### Public Functions

#### `create-event`
Create a new event with all details and parameters.

**Parameters:**
- `title` (string-ascii 64): Event name
- `description` (string-ascii 256): Event description
- `location` (string-ascii 96): Event venue/address
- `start-time` (uint): Start block height
- `end-time` (uint): End block height
- `max-capacity` (uint): Maximum attendees
- `requires-approval` (bool): Need organizer approval for RSVPs
- `is-public` (bool): Publicly visible and open for registration

**Returns:** Event ID (uint)

**Example:**
```clarity
;; Create a developer meetup for 50 people
(contract-call? .gathering-planner create-event
    "Web3 Developer Meetup Q1 2025"
    "Learn about Clarity smart contracts, network with developers, and share projects. Pizza and drinks provided!"
    "TechHub Coworking - 123 Main St, San Francisco"
    u1100000        ;; Start time (block height)
    u1100144        ;; End time (~1 day later)
    u50             ;; Max 50 attendees
    false           ;; No approval required
    true            ;; Public event
)
;; Returns: (ok u0)  <- Event ID
```

#### `register-for-event`
Register as an attendee for a public event.

**Parameters:**
- `event-id` (uint): Event to register for

**Returns:** Success boolean

**Restrictions:** Event must be public, active, not full, not already registered

**Example:**
```clarity
;; Register for the Web3 meetup
(contract-call? .gathering-planner register-for-event u0)
;; Returns: (ok true)
;; If requires-approval: false → Approved immediately
;; If requires-approval: true → Awaits organizer approval
```

#### `approve-attendee`
Approve an attendee's registration (organizer only, for approval-required events).

**Parameters:**
- `event-id` (uint): The event
- `attendee` (principal): Attendee to approve

**Returns:** Success boolean

**Restrictions:** Only organizer, event requires approval, attendee registered

**Example:**
```clarity
;; Approve Bob's registration for exclusive event
(contract-call? .gathering-planner approve-attendee
    u0
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
;; Returns: (ok true)
```

#### `check-in`
Check in an attendee at the event venue (organizer only).

**Parameters:**
- `event-id` (uint): The event
- `attendee` (principal): Attendee to check in

**Returns:** Success boolean

**Restrictions:** Only organizer, attendee registered and approved, not already checked in

**Example:**
```clarity
;; Check in Alice when she arrives at venue
(contract-call? .gathering-planner check-in
    u0
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
;; Returns: (ok true)
;; Alice's check-in recorded with timestamp
;; Event's checked-in-count incremented
```

#### `cancel-event`
Cancel an event (organizer only).

**Parameters:**
- `event-id` (uint): Event to cancel

**Returns:** Success boolean

**Restrictions:** Only organizer, event not already cancelled

**Example:**
```clarity
;; Cancel event due to venue issue
(contract-call? .gathering-planner cancel-event u0)
;; Returns: (ok true)
;; Event status changed to CANCELLED
;; Attendees can see cancellation on-chain
```

#### `update-event-status`
Update event status manually (organizer only).

**Parameters:**
- `event-id` (uint): The event
- `new-status` (uint): New status (u1-u4)

**Returns:** Success boolean

**Restrictions:** Only organizer

**Example:**
```clarity
;; Mark event as ongoing when it starts
(contract-call? .gathering-planner update-event-status u0 u2)
;; Status changed to ONGOING
```

### Read-Only Functions

#### `get-event-info`
Retrieves complete event details.

**Parameters:**
- `event-id` (uint)

**Returns:** Event object
```clarity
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
```

#### `get-registration-info`
Retrieves attendee's registration details.

**Parameters:**
- `event-id` (uint)
- `attendee` (principal)

**Returns:** Registration object
```clarity
{
    registered-at: uint,
    approved: bool,
    checked-in: bool,
    check-in-time: (optional uint)
}
```

#### `get-event-attendees`
Lists all registered attendees for an event.

**Parameters:**
- `event-id` (uint)

**Returns:** List of attendee principals (up to 200)

#### `get-attendee-events`
Lists all events an attendee registered for.

**Parameters:**
- `attendee` (principal)

**Returns:** List of event IDs (up to 50)

#### `get-organizer-events`
Lists all events created by an organizer.

**Parameters:**
- `organizer` (principal)

**Returns:** List of event IDs (up to 30)

#### `is-attendee-registered`
Checks if someone is registered for an event.

**Parameters:**
- `event-id` (uint)
- `attendee` (principal)

**Returns:** Boolean

**Example:**
```clarity
(contract-call? .gathering-planner is-attendee-registered u0 tx-sender)
;; Returns: true  <- You're registered
```

#### `get-available-spots`
Shows remaining capacity for an event.

**Parameters:**
- `event-id` (uint)

**Returns:** Number of available spots

**Example:**
```clarity
(contract-call? .gathering-planner get-available-spots u0)
;; Returns: (ok u15)  <- 15 spots left out of 50
```

#### `get-attendance-rate`
Calculates attendance rate (checked in / registered × 100).

**Parameters:**
- `event-id` (uint)

**Returns:** Attendance percentage (0-100)

**Example:**
```clarity
(contract-call? .gathering-planner get-attendance-rate u0)
;; Returns: (ok u70)  <- 70% attendance rate
;; 35 checked in out of 50 registered
```

## Event Status Codes

| Code | Status | Description |
|------|--------|-------------|
| u1 | UPCOMING | Event created, accepting registrations |
| u2 | ONGOING | Event in progress, check-ins active |
| u3 | COMPLETED | Event finished, final attendance recorded |
| u4 | CANCELLED | Event cancelled by organizer |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u800 | err-owner-only | Only organizer can perform action |
| u801 | err-not-found | Event or registration not found |
| u802 | err-event-full | Event at maximum capacity |
| u803 | err-already-registered | Already registered for event |
| u804 | err-not-registered | Not registered for event |
| u805 | err-event-cancelled | Event has been cancelled |
| u806 | err-event-ended | Event has ended |
| u807 | err-invalid-parameters | Invalid input parameters |
| u808 | err-already-checked-in | Attendee already checked in |

## Complete Workflow Examples

### Organizing a Public Meetup

```clarity
;; 1. Alice creates a blockchain workshop
(contract-call? .gathering-planner create-event
    "Blockchain Basics Workshop"
    "Hands-on introduction to blockchain technology and smart contracts"
    "Innovation Lab - 456 Tech Ave"
    u1105000        ;; Starts in ~5 days
    u1105144        ;; Ends after 1 day
    u30             ;; Max 30 people
    false           ;; Auto-approve registrations
    true            ;; Public event
)
;; Returns: (ok u0)

;; 2. Check event details
(contract-call? .gathering-planner get-event-info u0)
;; Shows: current-attendees: u0, max-capacity: u30

;; 3. Bob registers
(contract-call? .gathering-planner register-for-event u0)
;; Bob auto-approved, can attend

;; 4. Charlie registers
(contract-call? .gathering-planner register-for-event u0)
;; 2 attendees now

;; 5. Check remaining spots
(contract-call? .gathering-planner get-available-spots u0)
;; Returns: (ok u28)  <- 28 spots left

;; 6. Event day arrives - Alice checks in attendees
(contract-call? .gathering-planner check-in u0 'SP3FBR...)  ;; Bob
(contract-call? .gathering-planner check-in u0 'SP2J6Z...)  ;; Charlie

;; 7. Check attendance rate during event
(contract-call? .gathering-planner get-attendance-rate u0)
;; Returns: (ok u100)  <- 100% showed up!

;; 8. After event, mark as completed
(contract-call? .gathering-planner update-event-status u0 u3)
;; Event archived with full attendance record
```

### Organizing an Exclusive Event with Approval

```clarity
;; 1. Create VIP networking event (requires approval)
(contract-call? .gathering-planner create-event
    "Founders & Investors Dinner"
    "Exclusive networking for startup founders and angel investors"
    "Private Club - Invitation Only"
    u1110000
    u1110072        ;; 12-hour event
    u20             ;; Only 20 seats
    true            ;; Requires approval
    true            ;; Publicly visible (but approval needed)
)
;; Returns: (ok u1)

;; 2. Attendees register but need approval
;; Bob (founder) registers
(contract-call? .gathering-planner register-for-event u1)
;; Status: Registered but awaiting approval

;; 3. Check Bob's registration
(contract-call? .gathering-planner get-registration-info 
    u1 
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
;; Returns: { approved: false, checked-in: false, ... }

;; 4. Organizer reviews applications
(contract-call? .gathering-planner get-event-attendees u1)
;; Returns list of applicants

;; 5. Organizer approves qualified attendees
(contract-call? .gathering-planner approve-attendee u1 'SP3FBR...)  ;; Bob approved
;; Bob can now attend

;; 6. Try to check in unapproved attendee (fails)
(contract-call? .gathering-planner check-in u1 'SP2ABC...)
;; Returns: (err u800)  <- Not approved

;; 7. Check in approved attendees
(contract-call? .gathering-planner check-in u1 'SP3FBR...)
;; Bob checked in successfully
```

### Managing Event Cancellation

```clarity
;; 1. Event created for next month
(contract-call? .gathering-planner create-event
    "Annual Blockchain Summit"
    "Biggest blockchain conference of the year"
    "Convention Center"
    u1200000
    u1200720
    u500
    false
    true
)
;; Returns: (ok u2)

;; 2. 200 people register
;; ... multiple register-for-event calls ...

;; 3. Check registrations
(contract-call? .gathering-planner get-event-info u2)
;; Shows: current-attendees: u200

;; 4. Venue falls through - must cancel
(contract-call? .gathering-planner cancel-event u2)
;; Event cancelled

;; 5. Attendees check status
(contract-call? .gathering-planner get-event-info u2)
;; Shows: status: u4 (CANCELLED)
;; All 200 attendees see cancellation on-chain
```

### Tracking Personal Event History

```clarity
;; 1. Check all events you've registered for
(contract-call? .gathering-planner get-attendee-events tx-sender)
;; Returns: [u0, u3, u7, u12]  <- Registered for 4 events

;; 2. Check each event's status
(contract-call? .gathering-planner get-event-info u0)
;; Status: u3 (COMPLETED)

(contract-call? .gathering-planner get-event-info u3)
;; Status: u1 (UPCOMING)

;; 3. Check your attendance record
(contract-call? .gathering-planner get-registration-info u0 tx-sender)
;; Returns: { checked-in: true, check-in-time: (some u1100500), ... }

;; 4. Build attendance portfolio
;; You have proof of attendance for all checked-in events!
```

### Organizer Dashboard View

```clarity
;; 1. View all your organized events
(contract-call? .gathering-planner get-organizer-events tx-sender)
;; Returns: [u0, u1, u2]  <- You organized 3 events

;; 2. Check Event 0 performance
(contract-call? .gathering-planner get-event-info u0)
;; Shows: current-attendees: u50, checked-in-count: u45

(contract-call? .gathering-planner get-attendance-rate u0)
;; Returns: (ok u90)  <- 90% attendance rate

;; 3. View Event 1 attendee list
(contract-call? .gathering-planner get-event-attendees u1)
;; Returns list of all 20 attendees

;; 4. Check individual check-in status
(contract-call? .gathering-planner get-registration-info u1 'SP3FBR...)
;; Shows if specific person checked in

;; 5. Compare event performance
;; Event 0: 90% attendance (45/50)
;; Event 1: 80% attendance (16/20)
;; Event 2: 100% attendance (30/30)
```

## Real-World Applications

### Tech Conference Example
```
Event: "BlockchainCon 2025"
Capacity: 500 attendees
Registration: Public, auto-approve
Reality:
- 500 registered (full capacity)
- 425 checked in (85% attendance)
- On-chain proof of attendance for all 425
- Organizers have verified attendance records
```

### Exclusive Workshop Example
```
Event: "Advanced Smart Contract Security"
Capacity: 15 seats
Registration: Requires approval (expert level)
Reality:
- 45 applied
- 15 approved (vetted expertise)
- 14 checked in (93% attendance)
- Certificate eligibility verified on-chain
```

### Community Meetup Example
```
Event: "Monthly Developer Meetup"
Capacity: 40 attendees
Registration: Public, open to all
Reality:
- 35 registered
- 28 checked in (80% attendance)
- Organizer tracks regular attendees
- Community growth measurable on-chain
```

## Advantages Over Traditional Event Platforms

✅ **Transparent Capacity**: Public verification of available spots  
✅ **Immutable Records**: Cannot fake attendance or registrations  
✅ **Decentralized**: No platform can censor or delete events  
✅ **Verifiable Attendance**: Proof of attendance for certifications  
✅ **No Intermediaries**: Direct organizer-attendee relationship  
✅ **Global Access**: Anyone anywhere can organize/attend  
✅ **Privacy Options**: Public or private events supported  

## Security Considerations

- **Organizer Control**: Only event creator can approve/check-in/cancel
- **Capacity Enforcement**: Hard caps prevent over-registration
- **Double Registration Prevention**: Cannot register twice
- **Check-In Verification**: Cannot check in without approval
- **Status Validation**: Actions only allowed in appropriate states
- **Immutable History**: All registrations and check-ins permanent
- **Profile Limits**: Max 30 organized, 50 attended prevents spam

## Best Practices

### For Organizers:
1. **Set Realistic Capacity**: Based on venue size
2. **Clear Descriptions**: Help attendees decide if event fits
3. **Check In Promptly**: Record attendance as people arrive
4. **Update Status**: Mark ongoing/completed for clarity
5. **Review Analytics**: Use attendance rates to improve

### For Attendees:
1. **Register Early**: Popular events fill up fast
2. **Honor RSVPs**: Only register if you'll attend
3. **Check Status**: Verify event not cancelled before going
4. **Proof of Attendance**: Save check-in records for portfolio
5. **Provide Feedback**: Help organizers improve future events

### For Developers:
1. **Cache Event Lists**: Store active events off-chain for browsing
2. **Monitor Capacity**: Alert when events near full
3. **Generate QR Codes**: Create scannable check-in codes from event IDs
4. **Build Calendars**: Display events by date/location
5. **Track Reputation**: Use attendance rates for organizer trust

## Limitations

- **No Waitlist**: Cannot join queue when event full
- **No Ticket Transfer**: Cannot transfer registration to others
- **Fixed Capacity**: Cannot increase capacity after creation
- **No Partial Check-In**: Cannot track entry/exit for multi-day events
- **No Refunds**: No payment/refund system included
- **Single Check-In**: Cannot track re-entry

## Future Enhancements

- **Waitlist System**: Queue for sold-out events
- **Ticket Transfers**: Allow attendees to transfer spots
- **Dynamic Capacity**: Adjust capacity based on venue changes
- **Multi-Day Tracking**: Check-in for each day of conference
- **Payment Integration**: Add ticket pricing with escrow
- **Recurring Events**: Template for weekly/monthly events
- **Attendee Ratings**: Rate events and organizers
- **Calendar Integration**: Export to standard calendar formats
- **POAPs**: Issue NFT badges for attendance proof
- **Invitation System**: Private invite-only events

## Integration Example

```clarity
;; Building an event discovery platform

;; Get event details with attendance stats
(define-read-only (get-event-summary (event-id uint))
    (let
        (
            (event (unwrap! (contract-call? .gathering-planner get-event-info event-id) err-not-found))
            (spots (unwrap! (contract-call? .gathering-planner get-available-spots event-id) err-not-found))
            (rate (unwrap! (contract-call? .gathering-planner get-attendance-rate event-id) err-not-found))
        )
        (ok {
            event: event,
            available-spots: spots,
            attendance-rate: rate,
            is-full: (is-eq spots u0)
        })
    )
)
```

**Built to make event organization transparent, verifiable, and decentralized. 🎉**