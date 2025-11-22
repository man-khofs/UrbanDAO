;; title: UrbanDAO
;; version: 1.0.0
;; summary: Community planning governance contract for neighborhood development
;; description: Enables participatory voting on infrastructure projects and fund allocation for neighborhood development decisions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-proposal-not-passed (err u105))
(define-constant err-already-executed (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-proposal-active (err u109))

;; Proposal status constants
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-executed u4)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-data-var quorum-threshold uint u30) ;; 30% quorum required
(define-data-var approval-threshold uint u60) ;; 60% approval required

;; data maps

;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        funding-amount: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        status: uint,
        executed: bool
    }
)

;; Vote tracking - maps (proposal-id, voter) to vote
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

;; Community member voting power
(define-map voting-power
    principal
    uint
)

;; Track total voting power for quorum calculation
(define-data-var total-voting-power uint u0)

;; Fund allocation tracking
(define-map fund-allocations
    uint
    {recipient: principal, amount: uint, released: bool}
)

;; Authorization map for admin functions
(define-map authorized-admins
    principal
    bool
)

;; private functions

;; Calculate if quorum is met
(define-private (is-quorum-met (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) false))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-power (var-get total-voting-power))
        )
        (if (is-eq total-power u0)
            false
            (>= (* total-votes u100) (* total-power (var-get quorum-threshold)))
        )
    )
)

;; Calculate if proposal is approved
(define-private (is-approved (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) false))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        (if (is-eq total-votes u0)
            false
            (>= (* (get votes-for proposal) u100) (* total-votes (var-get approval-threshold)))
        )
    )
)

;; public functions

;; Initialize contract - set up initial admin
(define-public (initialize)
    (begin
        (map-set authorized-admins contract-owner true)
        (ok true)
    )
)

;; Add voting power to a community member (admin only)
(define-public (add-voting-power (member principal) (power uint))
    (let
        (
            (current-power (default-to u0 (map-get? voting-power member)))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-admins tx-sender))) err-unauthorized)
        (asserts! (> power u0) err-invalid-amount)
        (map-set voting-power member (+ current-power power))
        (var-set total-voting-power (+ (var-get total-voting-power) power))
        (ok true)
    )
)

;; Add funds to treasury
(define-public (add-to-treasury (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (funding-amount uint))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height (var-get voting-period)))
        )
        (asserts! (> (default-to u0 (map-get? voting-power tx-sender)) u0) err-unauthorized)
        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                category: category,
                funding-amount: funding-amount,
                start-block: start-block,
                end-block: end-block,
                votes-for: u0,
                votes-against: u0,
                status: status-active,
                executed: false
            }
        )
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-power (unwrap! (map-get? voting-power tx-sender) err-unauthorized))
        )
        ;; Check if already voted
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

        ;; Check if voting period is active
        (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-expired)
        (asserts! (is-eq (get status proposal) status-active) err-proposal-active)

        ;; Record vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, weight: voter-power}
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voter-power)})
            )
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voter-power)})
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
        )
        ;; Check if voting period has ended
        (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-active)
        (asserts! (is-eq (get status proposal) status-active) err-already-executed)

        ;; Check quorum and approval
        (if (and (is-quorum-met proposal-id) (is-approved proposal-id))
            (begin
                (map-set proposals proposal-id (merge proposal {status: status-passed}))
                (ok true)
            )
            (begin
                (map-set proposals proposal-id (merge proposal {status: status-rejected}))
                (ok false)
            )
        )
    )
)

;; Execute a passed proposal and allocate funds
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (funding-amount (get funding-amount proposal))
        )
        ;; Check if proposal passed and not already executed
        (asserts! (is-eq (get status proposal) status-passed) err-proposal-not-passed)
        (asserts! (not (get executed proposal)) err-already-executed)

        ;; Check if treasury has sufficient funds
        (asserts! (>= (var-get treasury-balance) funding-amount) err-insufficient-funds)

        ;; Transfer funds to proposer
        (if (> funding-amount u0)
            (begin
                (try! (as-contract (stx-transfer? funding-amount tx-sender (get proposer proposal))))
                (var-set treasury-balance (- (var-get treasury-balance) funding-amount))
            )
            true
        )

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal {executed: true, status: status-executed})
        )
        (map-set fund-allocations proposal-id
            {recipient: (get proposer proposal), amount: funding-amount, released: true}
        )
        (ok true)
    )
)

;; Admin function to add authorized admin
(define-public (add-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-admins new-admin true)
        (ok true)
    )
)

;; Admin function to remove authorized admin
(define-public (remove-admin (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-admins admin false)
        (ok true)
    )
)

;; Admin function to update voting period
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-admins tx-sender))) err-unauthorized)
        (var-set voting-period new-period)
        (ok true)
    )
)

;; Admin function to update quorum threshold
(define-public (set-quorum-threshold (new-threshold uint))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-admins tx-sender))) err-unauthorized)
        (asserts! (<= new-threshold u100) err-invalid-amount)
        (var-set quorum-threshold new-threshold)
        (ok true)
    )
)

;; Admin function to update approval threshold
(define-public (set-approval-threshold (new-threshold uint))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-admins tx-sender))) err-unauthorized)
        (asserts! (<= new-threshold u100) err-invalid-amount)
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details for a specific voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get voting power of a member
(define-read-only (get-voting-power (member principal))
    (default-to u0 (map-get? voting-power member))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get voting period
(define-read-only (get-voting-period)
    (ok (var-get voting-period))
)

;; Get quorum threshold
(define-read-only (get-quorum-threshold)
    (ok (var-get quorum-threshold))
)

;; Get approval threshold
(define-read-only (get-approval-threshold)
    (ok (var-get approval-threshold))
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (ok (var-get total-voting-power))
)

;; Check if address is admin
(define-read-only (is-admin (address principal))
    (ok (default-to false (map-get? authorized-admins address)))
)

;; Get fund allocation details
(define-read-only (get-fund-allocation (proposal-id uint))
    (map-get? fund-allocations proposal-id)
)

;; Check proposal status with quorum and approval
(define-read-only (get-proposal-status (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (ok {
            status: (get status proposal),
            quorum-met: (is-quorum-met proposal-id),
            approved: (is-approved proposal-id),
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal)
        })
    )
)
