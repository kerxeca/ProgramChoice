
;; title: ProgramChoice
;; version: 1.0.0
;; summary: A collaborative system for conference agenda planning and workshop prioritization
;; description: This contract allows users to propose workshops/sessions and vote on them to help plan conference agendas

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-VOTING-CLOSED (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-INVALID-PROPOSAL (err u104))
(define-constant ERR-PROPOSAL-EXISTS (err u105))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var proposal-counter uint u0)
(define-data-var voting-period uint u144) ;; ~24 hours in blocks (assuming 10min blocks)

;; Data maps
;; Proposals map: proposal-id -> proposal details
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposer: principal,
        votes-for: uint,
        votes-against: uint,
        voting-ends: uint,
        status: (string-ascii 20) ;; "active", "approved", "rejected", "expired"
    }
)

;; Votes map: (proposal-id, voter) -> vote
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool } ;; true = for, false = against
)

;; Authorized proposers map
(define-map authorized-proposers
    { proposer: principal }
    { authorized: bool }
)

;; Public functions

;; Initialize contract - authorize the deployer
(define-public (initialize)
    (begin
        (map-set authorized-proposers { proposer: CONTRACT-OWNER } { authorized: true })
        (ok true)
    )
)

;; Authorize a new proposer (only contract owner)
(define-public (authorize-proposer (proposer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-proposers { proposer: proposer } { authorized: true })
        (ok true)
    )
)

;; Revoke proposer authorization (only contract owner)
(define-public (revoke-proposer (proposer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-delete authorized-proposers { proposer: proposer })
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (voting-end (+ block-height (var-get voting-period)))
        )
        ;; Check if proposer is authorized
        (asserts! (is-authorized-proposer tx-sender) ERR-NOT-AUTHORIZED)

        ;; Create the proposal
        (map-set proposals
            { proposal-id: proposal-id }
            {
                title: title,
                description: description,
                proposer: tx-sender,
                votes-for: u0,
                votes-against: u0,
                voting-ends: voting-end,
                status: "active"
            }
        )

        ;; Increment proposal counter
        (var-set proposal-counter proposal-id)

        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (current-votes-for (get votes-for proposal))
            (current-votes-against (get votes-against proposal))
        )
        ;; Check if proposal exists and voting is still active
        (asserts! (is-eq (get status proposal) "active") ERR-VOTING-CLOSED)
        (asserts! (<= block-height (get voting-ends proposal)) ERR-VOTING-CLOSED)

        ;; Check if user has already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for }
        )

        ;; Update vote counts
        (if vote-for
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { votes-for: (+ current-votes-for u1) })
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { votes-against: (+ current-votes-against u1) })
            )
        )

        (ok true)
    )
)

;; Finalize a proposal (can be called by anyone after voting period ends)
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
        )
        ;; Check if voting period has ended
        (asserts! (> block-height (get voting-ends proposal)) ERR-VOTING-CLOSED)
        (asserts! (is-eq (get status proposal) "active") ERR-VOTING-CLOSED)

        ;; Determine outcome and update status
        (let
            (
                (new-status (if (> votes-for votes-against) "approved" "rejected"))
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { status: new-status })
            )
            (ok new-status)
        )
    )
)

;; Update voting period (only contract owner)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set voting-period new-period)
        (ok true)
    )
)

;; Read-only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if a user is authorized to create proposals
(define-read-only (is-authorized-proposer (proposer principal))
    (default-to false (get authorized (map-get? authorized-proposers { proposer: proposer })))
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
    (var-get proposal-counter)
)

;; Get current voting period
(define-read-only (get-voting-period)
    (var-get voting-period)
)

;; Get proposals by status (helper function to check if proposal has specific status)
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (ok (get status proposal))
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Check if voting is still active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (and
            (is-eq (get status proposal) "active")
            (<= block-height (get voting-ends proposal))
        )
        false
    )
)

;; Get vote tally for a proposal
(define-read-only (get-vote-tally (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal))
        })
        ERR-PROPOSAL-NOT-FOUND
    )
)

