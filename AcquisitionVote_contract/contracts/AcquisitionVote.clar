
;; title: AcquisitionVote
;; version: 1.0.0
;; summary: A specialized voting system for merger approvals and corporate restructuring decisions
;; description: This contract enables corporate stakeholders to propose and vote on acquisition and merger proposals with governance controls

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-vote (err u103))
(define-constant err-voting-ended (err u104))
(define-constant err-voting-not-ended (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-proposal-not-active (err u107))

;; data vars
;;
(define-data-var proposal-counter uint u0)
(define-data-var minimum-approval-threshold uint u51) ;; 51% required for approval

;; data maps
;;
(define-map proposals
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        target-company: (string-ascii 50),
        acquisition-value: uint,
        proposer: principal,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        total-eligible-voters: uint,
        status: (string-ascii 20), ;; "active", "approved", "rejected", "cancelled"
        executed: bool
    }
)

(define-map eligible-voters
    { proposal-id: uint, voter: principal }
    { voting-power: uint, has-voted: bool }
)

(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, voting-power: uint, block-height: uint }
)

(define-map board-members principal bool)

;; public functions
;;

;; Initialize contract with board members
(define-public (add-board-member (member principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set board-members member true))
    )
)

;; Remove board member
(define-public (remove-board-member (member principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete board-members member))
    )
)

;; Create a new acquisition proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (target-company (string-ascii 50))
    (acquisition-value uint)
    (voting-duration uint)
    (eligible-voter-list (list 100 { voter: principal, power: uint }))
)
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (start-block block-height)
            (end-block (+ block-height voting-duration))
            (total-power (fold + (map get-voting-power eligible-voter-list) u0))
        )
        (asserts! (default-to false (map-get? board-members tx-sender)) err-unauthorized)

        ;; Create the proposal
        (map-set proposals proposal-id {
            title: title,
            description: description,
            target-company: target-company,
            acquisition-value: acquisition-value,
            proposer: tx-sender,
            start-block: start-block,
            end-block: end-block,
            yes-votes: u0,
            no-votes: u0,
            total-eligible-voters: total-power,
            status: "active",
            executed: false
        })

        ;; Set up eligible voters
        (fold setup-eligible-voter eligible-voter-list proposal-id)

        ;; Update proposal counter
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-yes bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-info (unwrap! (map-get? eligible-voters { proposal-id: proposal-id, voter: tx-sender }) err-unauthorized))
            (voting-power (get voting-power voter-info))
        )
        ;; Check if proposal is active
        (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)
        ;; Check if voting period is still open
        (asserts! (<= block-height (get end-block proposal)) err-voting-ended)
        ;; Check if voter hasn't already voted
        (asserts! (not (get has-voted voter-info)) err-already-voted)

        ;; Record the vote
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } {
            vote: vote-yes,
            voting-power: voting-power,
            block-height: block-height
        })

        ;; Mark voter as having voted
        (map-set eligible-voters { proposal-id: proposal-id, voter: tx-sender }
            (merge voter-info { has-voted: true })
        )

        ;; Update vote counts
        (if vote-yes
            (map-set proposals proposal-id
                (merge proposal { yes-votes: (+ (get yes-votes proposal) voting-power) })
            )
            (map-set proposals proposal-id
                (merge proposal { no-votes: (+ (get no-votes proposal) voting-power) })
            )
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (approval-percentage (if (> total-votes u0)
                (* (/ (get yes-votes proposal) total-votes) u100)
                u0
            ))
        )
        ;; Check if voting period has ended
        (asserts! (> block-height (get end-block proposal)) err-voting-not-ended)
        ;; Check if proposal is still active
        (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)

        ;; Determine result and update status
        (let
            (
                (new-status (if (>= approval-percentage (var-get minimum-approval-threshold))
                    "approved"
                    "rejected"
                ))
            )
            (map-set proposals proposal-id
                (merge proposal { status: new-status })
            )
            (ok new-status)
        )
    )
)

;; Execute an approved proposal (placeholder for actual execution logic)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Only board members can execute
        (asserts! (default-to false (map-get? board-members tx-sender)) err-unauthorized)
        ;; Check if proposal is approved
        (asserts! (is-eq (get status proposal) "approved") err-proposal-not-active)
        ;; Check if not already executed
        (asserts! (not (get executed proposal)) err-proposal-not-active)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { executed: true })
        )

        ;; Here you would implement actual execution logic
        ;; For example: transfer funds, update ownership records, etc.

        (ok true)
    )
)

;; Cancel a proposal (only by proposer or contract owner)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Check authorization
        (asserts! (or (is-eq tx-sender (get proposer proposal))
                     (is-eq tx-sender contract-owner)) err-unauthorized)
        ;; Check if proposal is active
        (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)

        ;; Update status to cancelled
        (map-set proposals proposal-id
            (merge proposal { status: "cancelled" })
        )
        (ok true)
    )
)

;; Update minimum approval threshold (owner only)
(define-public (set-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-vote)
        (ok (var-set minimum-approval-threshold new-threshold))
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote information for a specific voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if an address is a board member
(define-read-only (is-board-member (member principal))
    (default-to false (map-get? board-members member))
)

;; Get eligible voter info
(define-read-only (get-voter-info (proposal-id uint) (voter principal))
    (map-get? eligible-voters { proposal-id: proposal-id, voter: voter })
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get minimum approval threshold
(define-read-only (get-approval-threshold)
    (var-get minimum-approval-threshold)
)

;; Get proposal results summary
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (let
            (
                (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
                (approval-percentage (if (> total-votes u0)
                    (* (/ (get yes-votes proposal) total-votes) u100)
                    u0
                ))
            )
            (some {
                proposal-id: proposal-id,
                status: (get status proposal),
                yes-votes: (get yes-votes proposal),
                no-votes: (get no-votes proposal),
                total-votes: total-votes,
                approval-percentage: approval-percentage,
                executed: (get executed proposal)
            })
        )
        none
    )
)

;; private functions
;;

;; Helper function to get voting power from list item
(define-private (get-voting-power (voter-item { voter: principal, power: uint }))
    (get power voter-item)
)

;; Helper function to setup eligible voters
(define-private (setup-eligible-voter (voter-item { voter: principal, power: uint }) (proposal-id uint))
    (begin
        (map-set eligible-voters
            { proposal-id: proposal-id, voter: (get voter voter-item) }
            { voting-power: (get power voter-item), has-voted: false }
        )
        proposal-id
    )
)
