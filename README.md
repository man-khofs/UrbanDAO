# UrbanDAO

A decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain for community-driven urban planning and neighborhood development governance.

## Overview

UrbanDAO enables community members to participate in neighborhood development decisions through a transparent, blockchain-based governance system. The contract facilitates proposal creation, weighted voting, and automated fund allocation for infrastructure projects and community initiatives.

## Features

### Proposal Management
- Create detailed proposals with title, description, category, and funding requirements
- Structured proposal lifecycle: Active → Passed/Rejected → Executed
- Automatic proposal tracking and identification
- Support for various project categories (infrastructure, parks, community programs, etc.)

### Weighted Voting System
- Democracy-based voting with configurable voting power per member
- One vote per member per proposal (prevents double voting)
- Time-bound voting periods with configurable duration
- Transparent vote counting with support for and against tallies
- Real-time vote tracking and results

### Governance Parameters
- **Quorum Requirement**: 30% of total voting power must participate (configurable)
- **Approval Threshold**: 60% of votes cast must be in favor (configurable)
- **Voting Period**: 1440 blocks (~10 days with 10-minute block times, configurable)
- All parameters adjustable by authorized admins

### Treasury Management
- Community-funded treasury using STX tokens
- Transparent fund tracking and allocation
- Automatic fund distribution upon proposal execution
- Detailed allocation records for all approved projects
- Insufficient funds protection

### Role-Based Access Control
- **Contract Owner**: Full administrative control (set on deployment)
- **Authorized Admins**: Can manage voting power and governance parameters
- **Community Members**: Can create proposals and vote (with assigned voting power)
- Secure admin management with add/remove functionality

### Security Features
- Proposal status validation at each lifecycle stage
- Voting period enforcement
- Double-voting prevention
- Authorization checks on all privileged operations
- Treasury balance verification before fund releases

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Token Standard**: STX (native Stacks token)

### Data Structures

**Proposals**
```clarity
{
    proposer: principal,
    title: string-ascii (max 100 chars),
    description: string-ascii (max 500 chars),
    category: string-ascii (max 50 chars),
    funding-amount: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    status: uint,
    executed: bool
}
```

**Votes**
```clarity
{
    vote: bool,
    weight: uint
}
```

**Fund Allocations**
```clarity
{
    recipient: principal,
    amount: uint,
    released: bool
}
```

### Proposal Status Codes
- `1` - Active (currently accepting votes)
- `2` - Passed (voting ended, quorum and approval met)
- `3` - Rejected (voting ended, failed quorum or approval)
- `4` - Executed (funds distributed, proposal completed)

## Installation

### Prerequisites
- Node.js (v18 or higher)
- Clarinet CLI
- Stacks Wallet (for deployment and interaction)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd UrbanDAO
```

2. Install dependencies:
```bash
cd UrbanDAO_contract
npm install
```

3. Verify contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

## Usage Examples

### Initialize the Contract

```clarity
;; Initialize contract and set up admin (run once after deployment)
(contract-call? .UrbanDAO initialize)
```

### Add Voting Power to Community Members

```clarity
;; Admin grants 100 voting power to a community member
(contract-call? .UrbanDAO add-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### Fund the Treasury

```clarity
;; Community member contributes 1000 STX to the treasury
(contract-call? .UrbanDAO add-to-treasury u1000000000)
```

### Create a Proposal

```clarity
;; Create a proposal for park renovation requiring 500 STX
(contract-call? .UrbanDAO create-proposal
    "Community Park Renovation"
    "Upgrade playground equipment and install new benches in Central Park. Includes safety surfacing and landscaping improvements."
    "Infrastructure"
    u500000000)
```

### Vote on a Proposal

```clarity
;; Vote in favor of proposal #1
(contract-call? .UrbanDAO vote u1 true)

;; Vote against proposal #1
(contract-call? .UrbanDAO vote u1 false)
```

### Finalize a Proposal

```clarity
;; After voting period ends, finalize to determine outcome
(contract-call? .UrbanDAO finalize-proposal u1)
```

### Execute a Passed Proposal

```clarity
;; Execute proposal #1 and distribute funds
(contract-call? .UrbanDAO execute-proposal u1)
```

### Query Proposal Status

```clarity
;; Get detailed proposal information
(contract-call? .UrbanDAO get-proposal u1)

;; Get proposal status with vote tallies
(contract-call? .UrbanDAO get-proposal-status u1)

;; Check treasury balance
(contract-call? .UrbanDAO get-treasury-balance)
```

### Administrative Functions

```clarity
;; Add a new admin (owner only)
(contract-call? .UrbanDAO add-admin 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Update voting period to 2880 blocks (~20 days)
(contract-call? .UrbanDAO set-voting-period u2880)

;; Update quorum to 40%
(contract-call? .UrbanDAO set-quorum-threshold u40)

;; Update approval threshold to 66%
(contract-call? .UrbanDAO set-approval-threshold u66)
```

## Contract Functions Documentation

### Public Functions

#### Initialization
- **initialize()**: Sets up the contract owner as the first authorized admin. Should be called once after deployment.

#### Proposal Lifecycle
- **create-proposal(title, description, category, funding-amount)**: Creates a new proposal. Requires caller to have voting power.
  - Returns: Proposal ID (uint)

- **vote(proposal-id, vote-for)**: Casts a weighted vote on an active proposal.
  - `vote-for`: true for yes, false for no
  - Returns: true on success

- **finalize-proposal(proposal-id)**: Finalizes a proposal after voting period ends. Determines if proposal passed based on quorum and approval thresholds.
  - Returns: true if passed, false if rejected

- **execute-proposal(proposal-id)**: Executes a passed proposal and transfers funds from treasury to proposer.
  - Returns: true on success

#### Treasury Management
- **add-to-treasury(amount)**: Transfers STX from caller to contract treasury.
  - Amount in micro-STX (1 STX = 1,000,000 micro-STX)
  - Returns: true on success

#### Administrative Functions
- **add-voting-power(member, power)**: Grants voting power to a community member. Admin only.
  - Returns: true on success

- **add-admin(new-admin)**: Adds a new authorized admin. Owner only.
  - Returns: true on success

- **remove-admin(admin)**: Removes an authorized admin. Owner only.
  - Returns: true on success

- **set-voting-period(new-period)**: Updates the voting period in blocks. Admin only.
  - Returns: true on success

- **set-quorum-threshold(new-threshold)**: Updates quorum requirement (0-100%). Admin only.
  - Returns: true on success

- **set-approval-threshold(new-threshold)**: Updates approval requirement (0-100%). Admin only.
  - Returns: true on success

### Read-Only Functions

- **get-proposal(proposal-id)**: Returns full proposal details
- **get-vote(proposal-id, voter)**: Returns vote details for specific voter
- **get-voting-power(member)**: Returns voting power of a member
- **get-treasury-balance()**: Returns current treasury balance in micro-STX
- **get-proposal-count()**: Returns total number of proposals created
- **get-voting-period()**: Returns current voting period in blocks
- **get-quorum-threshold()**: Returns current quorum requirement
- **get-approval-threshold()**: Returns current approval requirement
- **get-total-voting-power()**: Returns sum of all voting power
- **is-admin(address)**: Checks if address is an authorized admin
- **get-fund-allocation(proposal-id)**: Returns fund allocation details
- **get-proposal-status(proposal-id)**: Returns detailed status including quorum and approval check

## Deployment Guide

### Local Development Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .UrbanDAO initialize)
```

3. Set up initial community members and voting power

### Testnet Deployment

1. Configure Clarinet.toml with testnet settings

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Initialize contract:
```bash
clarinet call .UrbanDAO initialize --testnet
```

### Mainnet Deployment

1. Audit contract code and test thoroughly on testnet

2. Configure mainnet deployment settings

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize and configure governance parameters

5. Add initial admins and distribute voting power

## Governance Workflow

### Standard Proposal Lifecycle

1. **Preparation**: Community discusses potential projects
2. **Proposal Creation**: Member with voting power creates formal proposal
3. **Voting Period**: ~10 days for community to cast votes
4. **Finalization**: Anyone can finalize after voting period
5. **Execution**: If passed, funds are automatically distributed
6. **Implementation**: Proposer implements approved project

### Voting Example Calculation

**Scenario**:
- Total voting power: 1000
- Quorum: 30%
- Approval: 60%

**Proposal receives**:
- Votes for: 250 (from members with 250 voting power)
- Votes against: 100 (from members with 100 voting power)
- Total votes: 350

**Results**:
- Quorum met: 350/1000 = 35% ✓ (exceeds 30%)
- Approval met: 250/350 = 71.4% ✓ (exceeds 60%)
- **Proposal PASSES**

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Proposal not found |
| u102 | err-unauthorized | Caller lacks required permissions or voting power |
| u103 | err-already-voted | Voter has already cast vote on this proposal |
| u104 | err-proposal-expired | Voting period has ended |
| u105 | err-proposal-not-passed | Proposal did not pass (failed quorum or approval) |
| u106 | err-already-executed | Proposal has already been executed |
| u107 | err-insufficient-funds | Treasury has insufficient funds |
| u108 | err-invalid-amount | Invalid amount provided (must be > 0 or <= 100 for percentages) |
| u109 | err-proposal-active | Proposal voting period still active |

## Security Considerations

### Best Practices

1. **Voting Power Distribution**: Carefully consider voting power allocation to prevent centralization
2. **Treasury Management**: Regularly monitor treasury balance and fund inflows
3. **Proposal Review**: Community should thoroughly review proposals before voting
4. **Admin Management**: Limit number of admins and use multi-sig wallets for owner operations
5. **Parameter Changes**: Test governance parameter changes on testnet first

### Known Limitations

1. **Voting Power**: Admins have full control over voting power distribution
2. **Proposal Finalization**: Anyone can finalize a proposal after voting period
3. **Fund Distribution**: Funds are sent directly to proposer upon execution
4. **Immutable Proposals**: Proposals cannot be modified after creation
5. **No Vote Delegation**: Members must vote directly, no delegation mechanism

### Audit Recommendations

Before mainnet deployment, conduct thorough audits focusing on:
- Fund transfer security
- Access control mechanisms
- Vote counting accuracy
- Quorum and approval calculations
- Edge cases in proposal lifecycle

## Testing

### Run Unit Tests
```bash
npm test
```

### Run Tests with Coverage
```bash
npm run test:report
```

### Watch Mode for Development
```bash
npm run test:watch
```

### Manual Testing Checklist

- [ ] Deploy contract and initialize
- [ ] Add voting power to multiple members
- [ ] Fund treasury with sufficient STX
- [ ] Create various proposal types
- [ ] Test voting (for and against)
- [ ] Verify double-vote prevention
- [ ] Test proposal finalization
- [ ] Execute passed proposals
- [ ] Verify fund transfers
- [ ] Test admin functions
- [ ] Test governance parameter updates
- [ ] Verify all error conditions

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with clear description

## License

ISC

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Leverages the Clarinet SDK for development and testing.
