# Cove-Activate: Dynamic Consensus Pool DAO Governance Platform

## Description

Cove-Activate is a revolutionary DAO governance platform built on Stacks blockchain using Clarity smart contracts. It transforms traditional token-based voting through innovative "Dynamic Consensus Pools" - specialized governance domains where voting power is determined by expertise, reputation, and stake-time weighting rather than pure token holdings.

The platform implements a sophisticated triple-layer consensus mechanism:
- **Pool-level expert voting** with reputation-weighted influence
- **Cross-pool validation** for decentralized verification
- **Community ratification** with quadratic voting to prevent whale dominance

Key innovations include:
- **Reputation Mining**: Participants earn governance tokens through verified on-chain contributions
- **Liquid Budget Streaming**: Automated fund release based on milestone verification
- **Meritocratic Governance**: Influence earned through demonstrated expertise and contribution history
- **Stake-time Weighting**: Long-term participants gain increased voting power

## Features

### Consensus Pool Management
- Create specialized governance domains with defined expertise areas
- Join pools by staking tokens
- Track pool membership, total stake, and activity status
- Multi-pool participation for diverse governance involvement

### Reputation-Based Governance
- Earn reputation through verified contributions
- Submit contributions for peer validation
- Automated reputation scoring and token rewards
- Minimum reputation thresholds for proposal creation
- Voting power calculated from reputation, stake, and time commitment

### Proposal System
- Create governance proposals with budget requests and voting periods
- Multi-layered voting: expert votes and community votes
- Quadratic voting mechanism to prevent concentration of power
- Proposal status tracking (active, approved, rejected)
- Cross-pool validation support
- Automated finalization based on vote tallies

### Liquid Budget Streaming
- Create milestones linked to approved proposals
- Define budget allocations per milestone
- Peer verification system with configurable verification thresholds
- Automated fund release upon milestone completion
- Transparent tracking of released vs. allocated funds

### User Statistics & Analytics
- Track total reputation and governance tokens earned
- Monitor pools joined and proposals created
- Record voting participation history
- Comprehensive user activity profiles

### Administrative Controls
- Configure minimum reputation thresholds
- Enable/disable quadratic voting
- Deactivate pools when needed
- Owner-only administrative functions

## Contract Functions

### Read-Only Functions

#### `(get-pool (pool-id uint))`
Retrieves information about a consensus pool including name, domain expertise, total stake, member count, and active status.

#### `(get-pool-member (pool-id uint) (member principal))`
Fetches member data for a specific pool including reputation score, stake amount, contribution count, and voting power.

#### `(get-proposal (proposal-id uint))`
Returns complete proposal details including proposer, budget, voting status, vote counts, and timestamps.

#### `(get-vote (proposal-id uint) (voter principal))`
Gets voting record for a specific voter on a proposal.

#### `(get-milestone (milestone-id uint))`
Retrieves milestone information including budget allocation, verification status, and completion data.

#### `(get-user-stats (user principal))`
Returns aggregated user statistics across all pools and activities.

#### `(calculate-voting-power (pool-id uint) (member principal))`
Computes voting power using the formula: `(reputation × 2) + (stake ÷ 100) + (time-weight ÷ 10)`

#### `(calculate-quadratic-vote-power (vote-power uint))`
Applies quadratic voting transformation to prevent whale dominance: `power × 10 ÷ (power + 10)`

#### `(get-proposal-status (proposal-id uint))`
Returns the current status of a proposal (active, approved, or rejected).

### Public Functions

#### `(create-consensus-pool (name (string-ascii 50)) (domain-expertise (string-ascii 100)))`
Creates a new consensus pool with specified name and expertise domain. Returns the new pool ID.

#### `(join-pool (pool-id uint) (stake-amount uint))`
Allows users to join a consensus pool by staking tokens. Initializes member data and updates pool statistics.

#### `(create-proposal (pool-id uint) (title (string-ascii 100)) (description (string-utf8 500)) (budget-requested uint) (voting-period uint))`
Creates a governance proposal. Requires minimum reputation threshold. Returns new proposal ID.

#### `(vote-on-proposal (proposal-id uint) (vote-for bool))`
Casts a vote on an active proposal. Voting power calculated based on reputation, stake, and time. Quadratic transformation applied if enabled.

#### `(submit-contribution (pool-id uint) (contribution-type (string-ascii 50)) (contribution-id uint))`
Submits a contribution for reputation mining. Must be a pool member.

#### `(verify-contribution (contributor principal) (contribution-id uint))`
Verifies a submitted contribution. Awards reputation points and governance tokens to contributor.

#### `(create-milestone (proposal-id uint) (description (string-utf8 300)) (budget-allocation uint) (required-verifications uint))`
Creates a milestone for liquid budget streaming. Only proposal creator can create milestones.

#### `(verify-milestone (milestone-id uint) (verification-data (string-utf8 200)))`
Verifies a milestone. Pool members can verify. Milestone is marked complete when required verifications reached.

#### `(release-milestone-funds (milestone-id uint))`
Releases funds for a verified milestone. Only proposal creator can release funds.

#### `(finalize-proposal (proposal-id uint))`
Finalizes proposal voting after voting period ends. Updates status to approved or rejected based on vote totals.

#### `(set-minimum-reputation (threshold uint))`
Admin function to set minimum reputation required for creating proposals.

#### `(toggle-quadratic-voting)`
Admin function to enable or disable quadratic voting mechanism.

#### `(deactivate-pool (pool-id uint))`
Admin function to deactivate a consensus pool.

## Usage Examples

### Creating a Consensus Pool
```clarity
;; Create a pool focused on DeFi governance
(contract-call? .cove-activate create-consensus-pool "DeFi Governance" "Decentralized Finance and Protocol Design")
;; Returns: (ok u1) - Pool ID 1 created
```

### Joining a Pool
```clarity
;; Join pool 1 with 1000 tokens staked
(contract-call? .cove-activate join-pool u1 u1000)
;; Returns: (ok true)
```

### Submitting a Contribution
```clarity
;; Submit a code contribution to earn reputation
(contract-call? .cove-activate submit-contribution u1 "code-review" u1)
;; Returns: (ok true)
```

### Verifying a Contribution
```clarity
;; Verify another member's contribution
(contract-call? .cove-activate verify-contribution 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
;; Returns: (ok true)
;; Member receives 50 reputation points and 10 governance tokens
```

### Creating a Proposal
```clarity
;; Create a proposal requesting 5000 tokens with 144 block voting period
(contract-call? .cove-activate create-proposal
    u1
    "Fund Community Events"
    u"Allocate budget for quarterly community meetups and workshops"
    u5000
    u144)
;; Returns: (ok u1) - Proposal ID 1 created
```

### Voting on a Proposal
```clarity
;; Vote in favor of proposal 1
(contract-call? .cove-activate vote-on-proposal u1 true)
;; Returns: (ok true)
;; Vote power automatically calculated based on reputation and stake
```

### Creating a Milestone
```clarity
;; Create milestone for proposal 1 requiring 3 verifications
(contract-call? .cove-activate create-milestone
    u1
    u"Host first quarterly meetup with 50+ attendees"
    u1250
    u3)
;; Returns: (ok u1) - Milestone ID 1 created
```

### Verifying a Milestone
```clarity
;; Verify milestone completion with evidence
(contract-call? .cove-activate verify-milestone u1 u"Event completed on 2024-01-15 with 63 attendees. Photos and recordings available.")
;; Returns: (ok true)
```

### Releasing Milestone Funds
```clarity
;; Release funds after milestone verification
(contract-call? .cove-activate release-milestone-funds u1)
;; Returns: (ok u1250) - Amount released
```

### Finalizing a Proposal
```clarity
;; Finalize voting after voting period ends
(contract-call? .cove-activate finalize-proposal u1)
;; Returns: (ok "approved") or (ok "rejected")
```

### Checking User Statistics
```clarity
;; View your governance statistics
(contract-call? .cove-activate get-user-stats tx-sender)
;; Returns: {total-reputation: u150, total-tokens: u30, pools-joined: u2, proposals-created: u1, votes-cast: u5}
```

## Testing

To test the Cove-Activate smart contract:

1. **Run Clarinet Check**
   ```bash
   cd cove-activate
   clarinet check
   ```
   This validates the contract syntax and detects potential issues.

2. **Run Unit Tests**
   ```bash
   npm install
   npm test
   ```
   Execute the TypeScript test suite to verify contract functionality.

3. **Test in Clarinet Console**
   ```bash
   clarinet console
   ```
   Interactive REPL environment for manual contract testing.

4. **Key Test Scenarios**
   - Create multiple consensus pools with different domains
   - Join pools with varying stake amounts
   - Submit and verify contributions to test reputation mining
   - Create proposals with different budget requests
   - Vote with different reputation levels to test quadratic voting
   - Create and verify milestones to test liquid budget streaming
   - Test authorization controls (only owners can create milestones, etc.)
   - Verify voting power calculations with various reputation/stake combinations
   - Test proposal finalization after voting periods
   - Validate admin functions (set thresholds, toggle features)

5. **Deploy to Testnet**
   ```bash
   clarinet integrate
   ```
   Deploy to Stacks testnet for integration testing with real blockchain conditions.

### Expected Test Results
- All pool operations should succeed for valid inputs
- Reputation should increase upon verified contributions
- Voting power should scale with reputation and stake
- Quadratic voting should reduce large voting power advantages
- Milestones should only release funds after required verifications
- Proposals should finalize correctly based on vote tallies
- Admin functions should only succeed for contract owner
