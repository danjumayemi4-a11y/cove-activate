;; Cove-Activate - Dynamic Consensus Pool DAO Governance Platform
;; A revolutionary DAO governance system with expertise-weighted voting and liquid budget streaming

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-pool-not-found (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-invalid-pool (err u106))
(define-constant err-insufficient-reputation (err u107))
(define-constant err-milestone-not-found (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-already-member (err u110))
(define-constant err-not-member (err u111))
(define-constant err-not-found (err u112))
(define-constant err-already-verified (err u113))

;; Data Variables
(define-data-var pool-id-nonce uint u0)
(define-data-var proposal-id-nonce uint u0)
(define-data-var milestone-id-nonce uint u0)
(define-data-var governance-token-supply uint u0)
(define-data-var minimum-reputation-threshold uint u100)
(define-data-var quadratic-voting-enabled bool true)

;; Data Maps

;; Consensus Pools - Specialized governance domains
(define-map consensus-pools
    { pool-id: uint }
    {
        name: (string-ascii 50),
        domain-expertise: (string-ascii 100),
        total-stake: uint,
        member-count: uint,
        active: bool,
        created-at: uint
    }
)

;; Pool Members with reputation and stake-time weighting
(define-map pool-members
    { pool-id: uint, member: principal }
    {
        reputation-score: uint,
        stake-amount: uint,
        stake-time: uint,
        contribution-count: uint,
        voting-power: uint,
        joined-at: uint
    }
)

;; Governance Proposals
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        pool-id: uint,
        title: (string-ascii 100),
        description: (string-utf8 500),
        budget-requested: uint,
        voting-ends-at: uint,
        status: (string-ascii 20),
        expert-votes-for: uint,
        expert-votes-against: uint,
        community-votes-for: uint,
        community-votes-against: uint,
        cross-pool-validations: uint,
        created-at: uint
    }
)

;; Voting Records
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-power: uint,
        vote-type: (string-ascii 10),
        voted-at: uint
    }
)

;; Budget Streaming Milestones
(define-map milestones
    { milestone-id: uint }
    {
        proposal-id: uint,
        description: (string-utf8 300),
        budget-allocation: uint,
        released-amount: uint,
        verified: bool,
        verification-count: uint,
        required-verifications: uint,
        completed-at: (optional uint)
    }
)

;; Milestone Verifications
(define-map milestone-verifications
    { milestone-id: uint, verifier: principal }
    {
        verified: bool,
        verified-at: uint,
        verification-data: (string-utf8 200)
    }
)

;; Reputation Mining Contributions
(define-map contributions
    { contributor: principal, contribution-id: uint }
    {
        pool-id: uint,
        contribution-type: (string-ascii 50),
        reputation-earned: uint,
        tokens-earned: uint,
        verified: bool,
        timestamp: uint
    }
)

;; User Total Stats
(define-map user-stats
    { user: principal }
    {
        total-reputation: uint,
        total-tokens: uint,
        pools-joined: uint,
        proposals-created: uint,
        votes-cast: uint
    }
)

;; Read-only functions

(define-read-only (get-pool (pool-id uint))
    (map-get? consensus-pools { pool-id: pool-id })
)

(define-read-only (get-pool-member (pool-id uint) (member principal))
    (map-get? pool-members { pool-id: pool-id, member: member })
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-milestone (milestone-id uint))
    (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-user-stats (user principal))
    (default-to
        {
            total-reputation: u0,
            total-tokens: u0,
            pools-joined: u0,
            proposals-created: u0,
            votes-cast: u0
        }
        (map-get? user-stats { user: user })
    )
)

(define-read-only (calculate-voting-power (pool-id uint) (member principal))
    (let (
        (member-data (unwrap! (get-pool-member pool-id member) u0))
        (reputation (get reputation-score member-data))
        (stake (get stake-amount member-data))
        (time-weight (get stake-time member-data))
    )
        ;; Voting power = (reputation * 2) + (stake / 100) + (time-weight / 10)
        (+ (+ (* reputation u2) (/ stake u100)) (/ time-weight u10))
    )
)

(define-read-only (calculate-quadratic-vote-power (vote-power uint))
    (if (var-get quadratic-voting-enabled)
        ;; Simple quadratic approximation: power^0.5 ~= power * 10 / (power + 10)
        ;; This prevents whale dominance without recursion
        (/ (* vote-power u10) (+ vote-power u10))
        vote-power
    )
)

(define-read-only (get-proposal-status (proposal-id uint))
    (let (
        (proposal-data (unwrap! (get-proposal proposal-id) (err err-proposal-not-found)))
    )
        (ok (get status proposal-data))
    )
)

;; Public functions

;; Create a new consensus pool
(define-public (create-consensus-pool (name (string-ascii 50)) (domain-expertise (string-ascii 100)))
    (let (
        (new-pool-id (+ (var-get pool-id-nonce) u1))
    )
        (map-set consensus-pools
            { pool-id: new-pool-id }
            {
                name: name,
                domain-expertise: domain-expertise,
                total-stake: u0,
                member-count: u0,
                active: true,
                created-at: block-height
            }
        )
        (var-set pool-id-nonce new-pool-id)
        (ok new-pool-id)
    )
)

;; Join a consensus pool
(define-public (join-pool (pool-id uint) (stake-amount uint))
    (let (
        (pool-data (unwrap! (get-pool pool-id) err-pool-not-found))
        (existing-member (get-pool-member pool-id tx-sender))
    )
        (asserts! (get active pool-data) err-invalid-pool)
        (asserts! (is-none existing-member) err-already-member)

        (map-set pool-members
            { pool-id: pool-id, member: tx-sender }
            {
                reputation-score: u0,
                stake-amount: stake-amount,
                stake-time: block-height,
                contribution-count: u0,
                voting-power: u0,
                joined-at: block-height
            }
        )

        (map-set consensus-pools
            { pool-id: pool-id }
            (merge pool-data {
                member-count: (+ (get member-count pool-data) u1),
                total-stake: (+ (get total-stake pool-data) stake-amount)
            })
        )

        (update-user-stats-pools tx-sender)
        (ok true)
    )
)

;; Create a governance proposal
(define-public (create-proposal
    (pool-id uint)
    (title (string-ascii 100))
    (description (string-utf8 500))
    (budget-requested uint)
    (voting-period uint)
)
    (let (
        (new-proposal-id (+ (var-get proposal-id-nonce) u1))
        (pool-data (unwrap! (get-pool pool-id) err-pool-not-found))
        (member-data (unwrap! (get-pool-member pool-id tx-sender) err-not-member))
    )
        (asserts! (>= (get reputation-score member-data) (var-get minimum-reputation-threshold)) err-insufficient-reputation)

        (map-set proposals
            { proposal-id: new-proposal-id }
            {
                proposer: tx-sender,
                pool-id: pool-id,
                title: title,
                description: description,
                budget-requested: budget-requested,
                voting-ends-at: (+ block-height voting-period),
                status: "active",
                expert-votes-for: u0,
                expert-votes-against: u0,
                community-votes-for: u0,
                community-votes-against: u0,
                cross-pool-validations: u0,
                created-at: block-height
            }
        )

        (var-set proposal-id-nonce new-proposal-id)
        (update-user-stats-proposals tx-sender)
        (ok new-proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let (
        (proposal-data (unwrap! (get-proposal proposal-id) err-proposal-not-found))
        (pool-id (get pool-id proposal-data))
        (member-data (unwrap! (get-pool-member pool-id tx-sender) err-not-member))
        (existing-vote (get-vote proposal-id tx-sender))
        (voting-power (calculate-voting-power pool-id tx-sender))
        (quadratic-power (calculate-quadratic-vote-power voting-power))
    )
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (<= block-height (get voting-ends-at proposal-data)) err-voting-closed)

        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote-power: quadratic-power,
                vote-type: (if vote-for "for" "against"),
                voted-at: block-height
            }
        )

        (if vote-for
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal-data {
                    expert-votes-for: (+ (get expert-votes-for proposal-data) quadratic-power)
                })
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal-data {
                    expert-votes-against: (+ (get expert-votes-against proposal-data) quadratic-power)
                })
            )
        )

        (update-user-stats-votes tx-sender)
        (ok true)
    )
)

;; Submit a contribution for reputation mining
(define-public (submit-contribution
    (pool-id uint)
    (contribution-type (string-ascii 50))
    (contribution-id uint)
)
    (let (
        (pool-data (unwrap! (get-pool pool-id) err-pool-not-found))
        (member-data (unwrap! (get-pool-member pool-id tx-sender) err-not-member))
        (reputation-reward u50)
        (token-reward u10)
    )
        (map-set contributions
            { contributor: tx-sender, contribution-id: contribution-id }
            {
                pool-id: pool-id,
                contribution-type: contribution-type,
                reputation-earned: reputation-reward,
                tokens-earned: token-reward,
                verified: false,
                timestamp: block-height
            }
        )

        (ok true)
    )
)

;; Verify a contribution (reputation mining)
(define-public (verify-contribution (contributor principal) (contribution-id uint))
    (let (
        (contribution-data (unwrap! (map-get? contributions { contributor: contributor, contribution-id: contribution-id }) err-not-found))
        (pool-id (get pool-id contribution-data))
        (member-data (unwrap! (get-pool-member pool-id contributor) err-not-member))
    )
        (asserts! (not (get verified contribution-data)) err-already-verified)

        ;; Mark contribution as verified
        (map-set contributions
            { contributor: contributor, contribution-id: contribution-id }
            (merge contribution-data { verified: true })
        )

        ;; Update member reputation
        (map-set pool-members
            { pool-id: pool-id, member: contributor }
            (merge member-data {
                reputation-score: (+ (get reputation-score member-data) (get reputation-earned contribution-data)),
                contribution-count: (+ (get contribution-count member-data) u1)
            })
        )

        ;; Update governance tokens
        (var-set governance-token-supply (+ (var-get governance-token-supply) (get tokens-earned contribution-data)))

        (update-user-stats-reputation contributor (get reputation-earned contribution-data) (get tokens-earned contribution-data))
        (ok true)
    )
)

;; Create a milestone for liquid budget streaming
(define-public (create-milestone
    (proposal-id uint)
    (description (string-utf8 300))
    (budget-allocation uint)
    (required-verifications uint)
)
    (let (
        (new-milestone-id (+ (var-get milestone-id-nonce) u1))
        (proposal-data (unwrap! (get-proposal proposal-id) err-proposal-not-found))
    )
        (asserts! (is-eq (get proposer proposal-data) tx-sender) err-not-authorized)

        (map-set milestones
            { milestone-id: new-milestone-id }
            {
                proposal-id: proposal-id,
                description: description,
                budget-allocation: budget-allocation,
                released-amount: u0,
                verified: false,
                verification-count: u0,
                required-verifications: required-verifications,
                completed-at: none
            }
        )

        (var-set milestone-id-nonce new-milestone-id)
        (ok new-milestone-id)
    )
)

;; Verify a milestone
(define-public (verify-milestone (milestone-id uint) (verification-data (string-utf8 200)))
    (let (
        (milestone-data (unwrap! (get-milestone milestone-id) err-milestone-not-found))
        (proposal-id (get proposal-id milestone-data))
        (proposal-data (unwrap! (get-proposal proposal-id) err-proposal-not-found))
        (pool-id (get pool-id proposal-data))
        (member-data (unwrap! (get-pool-member pool-id tx-sender) err-not-member))
    )
        (map-set milestone-verifications
            { milestone-id: milestone-id, verifier: tx-sender }
            {
                verified: true,
                verified-at: block-height,
                verification-data: verification-data
            }
        )

        (let (
            (new-verification-count (+ (get verification-count milestone-data) u1))
        )
            (map-set milestones
                { milestone-id: milestone-id }
                (merge milestone-data {
                    verification-count: new-verification-count,
                    verified: (>= new-verification-count (get required-verifications milestone-data))
                })
            )
        )

        (ok true)
    )
)

;; Release milestone funds
(define-public (release-milestone-funds (milestone-id uint))
    (let (
        (milestone-data (unwrap! (get-milestone milestone-id) err-milestone-not-found))
        (proposal-data (unwrap! (get-proposal (get proposal-id milestone-data)) err-proposal-not-found))
    )
        (asserts! (get verified milestone-data) err-not-authorized)
        (asserts! (is-eq (get proposer proposal-data) tx-sender) err-not-authorized)

        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone-data {
                released-amount: (get budget-allocation milestone-data),
                completed-at: (some block-height)
            })
        )

        (ok (get budget-allocation milestone-data))
    )
)

;; Finalize proposal voting
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal-data (unwrap! (get-proposal proposal-id) err-proposal-not-found))
        (total-for (+ (get expert-votes-for proposal-data) (get community-votes-for proposal-data)))
        (total-against (+ (get expert-votes-against proposal-data) (get community-votes-against proposal-data)))
    )
        (asserts! (> block-height (get voting-ends-at proposal-data)) err-voting-closed)

        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal-data {
                status: (if (> total-for total-against) "approved" "rejected")
            })
        )

        (ok (if (> total-for total-against) "approved" "rejected"))
    )
)

;; Helper functions

(define-private (update-user-stats-pools (user principal))
    (let (
        (stats (get-user-stats user))
    )
        (map-set user-stats
            { user: user }
            (merge stats {
                pools-joined: (+ (get pools-joined stats) u1)
            })
        )
    )
)

(define-private (update-user-stats-proposals (user principal))
    (let (
        (stats (get-user-stats user))
    )
        (map-set user-stats
            { user: user }
            (merge stats {
                proposals-created: (+ (get proposals-created stats) u1)
            })
        )
    )
)

(define-private (update-user-stats-votes (user principal))
    (let (
        (stats (get-user-stats user))
    )
        (map-set user-stats
            { user: user }
            (merge stats {
                votes-cast: (+ (get votes-cast stats) u1)
            })
        )
    )
)

(define-private (update-user-stats-reputation (user principal) (reputation-earned uint) (tokens-earned uint))
    (let (
        (stats (get-user-stats user))
    )
        (map-set user-stats
            { user: user }
            (merge stats {
                total-reputation: (+ (get total-reputation stats) reputation-earned),
                total-tokens: (+ (get total-tokens stats) tokens-earned)
            })
        )
    )
)

;; Admin functions

(define-public (set-minimum-reputation (threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set minimum-reputation-threshold threshold)
        (ok true)
    )
)

(define-public (toggle-quadratic-voting)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set quadratic-voting-enabled (not (var-get quadratic-voting-enabled)))
        (ok (var-get quadratic-voting-enabled))
    )
)

(define-public (deactivate-pool (pool-id uint))
    (let (
        (pool-data (unwrap! (get-pool pool-id) err-pool-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set consensus-pools
            { pool-id: pool-id }
            (merge pool-data { active: false })
        )
        (ok true)
    )
)
