# UrbanDAO Smart Contract

## Overview
Community planning governance contract for neighborhood development decisions and infrastructure project prioritization via participatory voting and fund allocation.

## Key Features

### 1. **Proposal Management**
- Create infrastructure proposals with title, description, category, and funding amount
- Track proposal lifecycle: Active → Passed/Rejected → Executed
- Automatic proposal ID tracking

### 2. **Weighted Voting System**
- Vote with weighted voting power (admin-assigned)
- Prevent double voting
- Time-bound voting periods (~10 days default)
- Track votes-for and votes-against

### 3. **Governance Thresholds**
- **Quorum**: 30% of total voting power (configurable)
- **Approval**: 60% of votes cast (configurable)
- **Voting Period**: 1440 blocks (~10 days, configurable)

### 4. **Fund Management**
- Community treasury for project funding
- STX token-based funding
- Automatic fund distribution upon proposal execution
- Fund allocation tracking

### 5. **Role-Based Access Control**
- Contract owner (deployer)
- Authorized admins (can be added/removed by owner)
- Community members with voting power

## Public Functions

### Governance Functions
- `create-proposal` - Create new infrastructure proposal (requires voting power)
- `vote` - Cast weighted vote on proposal (for/against)
- `finalize-proposal` - Close voting and determine outcome
- `execute-proposal` - Distribute funds to passed proposals

### Treasury Functions
- `add-to-treasury` - Contribute STX to community treasury

### Admin Functions
- `add-voting-power` - Grant voting power to community members
- `add-admin` / `remove-admin` - Manage authorized admins
- `set-voting-period` - Adjust voting duration
- `set-quorum-threshold` - Adjust quorum requirement (0-100%)
- `set-approval-threshold` - Adjust approval requirement (0-100%)

## Read-Only Functions
- `get-proposal` - Get proposal details
- `get-vote` - Check specific vote
- `get-voting-power` - Check member's voting power
- `get-treasury-balance` - View available funds
- `get-proposal-count` - Total proposals created
- `get-proposal-status` - Detailed proposal status with quorum/approval check
- Configuration getters: `get-voting-period`, `get-quorum-threshold`, etc.

## Workflow Example

1. **Setup**: Deploy contract, add voting power to community members
2. **Fund Treasury**: Community members add STX to treasury
3. **Propose**: Member creates proposal for park renovation (500 STX)
4. **Vote**: Members vote during 10-day period
5. **Finalize**: After period ends, check if quorum (30%) and approval (60%) met
6. **Execute**: If passed, funds automatically transfer to proposer

## Error Codes
- `u100` - Owner only
- `u101` - Not found
- `u102` - Unauthorized
- `u103` - Already voted
- `u104` - Proposal expired
- `u105` - Proposal not passed
- `u106` - Already executed
- `u107` - Insufficient funds
- `u108` - Invalid amount
- `u109` - Proposal still active

## Deployment Notes
- Built for Clarity 3 on Stacks blockchain
- Compiled successfully with Clarinet
- Ready for testing and deployment
