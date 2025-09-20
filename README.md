# WildlifeVote

WildlifeVote is a conservation democracy platform for protected area designation and habitat preservation built on the Stacks blockchain. This smart contract enables stakeholders to propose, vote on, and establish protected wildlife areas through a transparent democratic process.

## Overview

WildlifeVote empowers communities and conservation organizations to democratically decide on wildlife protection areas. The platform ensures that decisions about habitat preservation are made collectively by registered stakeholders who have a vested interest in conservation outcomes.

## Features

- **Democratic Governance**: Stakeholder-driven decision making for protected area designation
- **Stake-Based Participation**: Voters must stake STX tokens to participate, ensuring commitment
- **Transparent Voting**: All votes are recorded on-chain with full transparency
- **Quorum Requirements**: 51% participation threshold ensures representative decisions
- **Time-Bounded Voting**: 24-hour voting periods for timely decision making
- **Protected Area Registry**: Permanent on-chain record of established conservation areas
- **Stake Recovery**: Participants can withdraw their stakes when leaving the platform

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Key Parameters

- **Voting Period**: 144 blocks (~24 hours)
- **Minimum Stake**: 1,000,000 microSTX (1 STX)
- **Quorum Threshold**: 51% of registered voters
- **Block Time**: ~10 minutes (Stacks network)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for local development
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WildlifeVote
```

2. Navigate to the contract directory:
```bash
cd WildlifeVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Registering as a Voter

To participate in the voting process, users must first register with a minimum stake:

```clarity
;; Register with 1 STX stake
(contract-call? .WildlifeVote register-voter u1000000)
```

### Creating a Proposal

Registered voters can create proposals for new protected areas:

```clarity
;; Create a proposal for a new wildlife sanctuary
(contract-call? .WildlifeVote create-proposal
  "Yellowstone Expansion"
  "Expand Yellowstone National Park to include additional wolf habitat corridors"
  "Wyoming, USA - Northern Boundary"
  u50000000  ;; 50,000 square meters
  u2000000   ;; 2 STX stake
)
```

### Voting on Proposals

Registered voters can vote on active proposals:

```clarity
;; Vote in favor of proposal #1
(contract-call? .WildlifeVote vote u1 true)

;; Vote against proposal #2
(contract-call? .WildlifeVote vote u2 false)
```

### Finalizing Proposals

Anyone can finalize a proposal after the voting period ends:

```clarity
;; Finalize proposal #1 after voting period
(contract-call? .WildlifeVote finalize-proposal u1)
```

### Implementing Approved Proposals

Contract owners can implement passed proposals to create protected areas:

```clarity
;; Implement proposal #1 as a protected area
(contract-call? .WildlifeVote implement-proposal u1 "Yellowstone Wildlife Corridor")
```

## Contract Functions

### Public Functions

#### `register-voter(stake-amount)`
Register as a voter by staking STX tokens.
- **Parameters**: `stake-amount` (uint) - Amount in microSTX (minimum 1,000,000)
- **Returns**: `(response bool uint)`

#### `create-proposal(title, description, location, area-size, stake-amount)`
Create a new conservation proposal.
- **Parameters**:
  - `title` (string-ascii 100) - Proposal title
  - `description` (string-ascii 500) - Detailed description
  - `location` (string-ascii 200) - Geographic location
  - `area-size` (uint) - Size in square meters
  - `stake-amount` (uint) - Proposal stake in microSTX
- **Returns**: `(response uint uint)` - Proposal ID on success

#### `vote(proposal-id, support)`
Vote on an active proposal.
- **Parameters**:
  - `proposal-id` (uint) - ID of the proposal
  - `support` (bool) - true for yes, false for no
- **Returns**: `(response bool uint)`

#### `finalize-proposal(proposal-id)`
Finalize voting results after the voting period ends.
- **Parameters**: `proposal-id` (uint) - ID of the proposal
- **Returns**: `(response string-ascii uint)`

#### `implement-proposal(proposal-id, area-name)`
Implement a passed proposal as a protected area (owner only).
- **Parameters**:
  - `proposal-id` (uint) - ID of the passed proposal
  - `area-name` (string-ascii 100) - Name for the protected area
- **Returns**: `(response bool uint)`

#### `withdraw-stake()`
Withdraw stake and unregister as a voter.
- **Returns**: `(response uint uint)` - Amount withdrawn

### Read-Only Functions

#### `get-proposal(proposal-id)`
Get detailed information about a proposal.

#### `get-protected-area(area-id)`
Get information about a protected area.

#### `is-registered-voter(user)`
Check if a user is a registered voter.

#### `get-voter-stake(user)`
Get the stake amount for a registered voter.

#### `has-voted(proposal-id, user)`
Check if a user has voted on a specific proposal.

#### `get-vote(proposal-id, user)`
Get a user's vote on a specific proposal.

#### `get-total-registered-voters()`
Get the total number of registered voters.

#### `get-next-proposal-id()`
Get the next available proposal ID.

#### `get-proposal-status(proposal-id)`
Get comprehensive voting status for a proposal.

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract WildlifeVote
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments apply --deployment testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments apply --deployment mainnet
```

## Security Considerations

### Access Controls
- Only registered voters can create proposals and vote
- Only the contract owner can implement passed proposals
- Voters can only vote once per proposal

### Economic Security
- Minimum stake requirements prevent spam proposals
- Stake-based voting ensures economic alignment
- Stakes are returned after proposal finalization

### Voting Integrity
- Time-bounded voting periods prevent indefinite proposals
- Quorum requirements ensure representative participation
- Transparent vote counting with on-chain verification

### Known Limitations
- No mechanism for proposal amendments once created
- Fixed voting period cannot be adjusted per proposal
- Single-stage voting process (no delegation or proxy voting)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-OWNER-ONLY | Action restricted to contract owner |
| 101 | ERR-NOT-FOUND | Requested resource not found |
| 102 | ERR-UNAUTHORIZED | User not authorized for action |
| 103 | ERR-INVALID-PROPOSAL | Proposal parameters invalid |
| 104 | ERR-ALREADY-VOTED | User already voted on proposal |
| 105 | ERR-VOTING-CLOSED | Voting period has ended |
| 106 | ERR-INSUFFICIENT-STAKE | Stake amount below minimum |
| 107 | ERR-PROPOSAL-NOT-ACTIVE | Proposal not in active state |

## Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For support and questions, please open an issue in the repository or contact the development team.

---

Built with Clarity on Stacks for transparent, democratic conservation governance.