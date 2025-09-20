# ProgramChoice

A collaborative system for conference agenda planning and workshop prioritization built on the Stacks blockchain using Clarity smart contracts.

## Description

ProgramChoice enables conference organizers and communities to democratically decide on workshop sessions and program content through a transparent voting mechanism. Authorized proposers can submit workshop ideas, and community members can vote to prioritize the most desired sessions for conference agendas.

## Features

- **Proposal Management**: Authorized users can create workshop/session proposals with titles and descriptions
- **Democratic Voting**: Community members can vote for or against proposals during active voting periods
- **Authorization System**: Contract owner can authorize/revoke proposal creation permissions
- **Automatic Finalization**: Proposals are automatically finalized based on vote outcomes after voting periods end
- **Transparent Tracking**: All proposals, votes, and outcomes are recorded on-chain
- **Configurable Voting Periods**: Contract owner can adjust voting duration as needed

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Default Voting Period**: 144 blocks (~24 hours assuming 10-minute blocks)

### Contract Architecture

The contract uses three main data structures:
- `proposals`: Maps proposal IDs to proposal details (title, description, votes, status)
- `votes`: Maps (proposal-id, voter) pairs to vote records
- `authorized-proposers`: Maps principals to authorization status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (for development tools)
- [Stacks CLI](https://github.com/blockstack/stacks-blockchain) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProgramChoice
```

2. Install dependencies:
```bash
cd ProgramChoice_contract
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Deploy and Initialize Contract

```clarity
;; Deploy the contract and initialize the owner as authorized proposer
(contract-call? .ProgramChoice initialize)
```

### Authorize New Proposers

```clarity
;; Only contract owner can authorize new proposers
(contract-call? .ProgramChoice authorize-proposer 'SP1EXAMPLE...)
```

### Create a Workshop Proposal

```clarity
;; Authorized proposers can create new proposals
(contract-call? .ProgramChoice create-proposal
    "Advanced Stacks Development"
    "Deep dive into Clarity smart contracts and DeFi protocols on Stacks")
```

### Vote on Proposals

```clarity
;; Vote in favor of proposal #1
(contract-call? .ProgramChoice vote u1 true)

;; Vote against proposal #1
(contract-call? .ProgramChoice vote u1 false)
```

### Finalize Completed Proposals

```clarity
;; Anyone can finalize a proposal after voting period ends
(contract-call? .ProgramChoice finalize-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract and authorizes the deployer as the first proposer.
- **Access**: Anyone (typically called once by deployer)
- **Returns**: `(ok true)` on success

#### `authorize-proposer(proposer: principal)`
Grants proposal creation rights to a principal.
- **Access**: Contract owner only
- **Parameters**: `proposer` - Principal to authorize
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED` if caller is not contract owner

#### `revoke-proposer(proposer: principal)`
Removes proposal creation rights from a principal.
- **Access**: Contract owner only
- **Parameters**: `proposer` - Principal to revoke
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED` if caller is not contract owner

#### `create-proposal(title: string-ascii, description: string-ascii)`
Creates a new workshop/session proposal.
- **Access**: Authorized proposers only
- **Parameters**:
  - `title` - Proposal title (max 100 characters)
  - `description` - Proposal description (max 500 characters)
- **Returns**: `(ok proposal-id)` with the new proposal ID
- **Errors**: `ERR-NOT-AUTHORIZED` if caller is not authorized

#### `vote(proposal-id: uint, vote-for: bool)`
Casts a vote on an active proposal.
- **Access**: Anyone
- **Parameters**:
  - `proposal-id` - ID of proposal to vote on
  - `vote-for` - `true` to vote in favor, `false` to vote against
- **Returns**: `(ok true)` on successful vote
- **Errors**:
  - `ERR-PROPOSAL-NOT-FOUND` if proposal doesn't exist
  - `ERR-VOTING-CLOSED` if voting period has ended
  - `ERR-ALREADY-VOTED` if user has already voted

#### `finalize-proposal(proposal-id: uint)`
Finalizes a proposal after voting period ends.
- **Access**: Anyone
- **Parameters**: `proposal-id` - ID of proposal to finalize
- **Returns**: `(ok status)` with final status ("approved" or "rejected")
- **Errors**:
  - `ERR-PROPOSAL-NOT-FOUND` if proposal doesn't exist
  - `ERR-VOTING-CLOSED` if voting period hasn't ended or already finalized

#### `set-voting-period(new-period: uint)`
Updates the default voting period for new proposals.
- **Access**: Contract owner only
- **Parameters**: `new-period` - New voting period in blocks
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED` if caller is not contract owner

### Read-Only Functions

- `get-proposal(proposal-id: uint)` - Retrieves proposal details
- `get-user-vote(proposal-id: uint, voter: principal)` - Gets user's vote on a proposal
- `is-authorized-proposer(proposer: principal)` - Checks if user can create proposals
- `get-proposal-counter()` - Returns current proposal counter
- `get-voting-period()` - Returns current voting period setting
- `get-proposal-status(proposal-id: uint)` - Gets proposal status
- `is-voting-active(proposal-id: uint)` - Checks if proposal voting is still active
- `get-vote-tally(proposal-id: uint)` - Returns vote counts for a proposal

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Steps

1. Call `initialize()` to set up the contract
2. Authorize additional proposers using `authorize-proposer()`
3. Configure voting period if different from default using `set-voting-period()`

## Security Notes

### Access Controls
- Only the contract owner can authorize/revoke proposers and modify voting periods
- Proposal creation is restricted to authorized users only
- Each user can only vote once per proposal

### Voting Integrity
- Votes are permanently recorded on-chain and cannot be changed
- Proposals automatically close after the voting period expires
- Vote tallying is transparent and verifiable

### Error Handling
The contract includes comprehensive error codes:
- `ERR-NOT-AUTHORIZED` (100): Unauthorized access attempt
- `ERR-PROPOSAL-NOT-FOUND` (101): Invalid proposal ID
- `ERR-VOTING-CLOSED` (102): Voting period ended or proposal finalized
- `ERR-ALREADY-VOTED` (103): User has already voted on this proposal
- `ERR-INVALID-PROPOSAL` (104): Invalid proposal data
- `ERR-PROPOSAL-EXISTS` (105): Proposal already exists

### Best Practices
- Regularly monitor authorized proposers and revoke access when necessary
- Set appropriate voting periods based on community size and engagement patterns
- Consider the implications of proposal limits and spam prevention
- Ensure proper testing before mainnet deployment

## Contributing

This project uses Clarinet for development and testing. Please follow Clarity best practices and include comprehensive tests for any new features.

## License

[Specify your license here]