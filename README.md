# AcquisitionVote

A specialized voting system for merger approvals and corporate restructuring decisions built on the Stacks blockchain using Clarity smart contracts.

## Description

AcquisitionVote enables corporate stakeholders to propose and vote on acquisition and merger proposals with governance controls. The system provides a transparent, immutable, and decentralized approach to corporate decision-making for high-stakes transactions.

## Features

- **Proposal Management**: Board members can create detailed acquisition proposals with target company information and acquisition values
- **Weighted Voting**: Support for voting power distribution among eligible voters
- **Governance Controls**: Board member authorization and contract owner privileges
- **Flexible Voting Periods**: Configurable voting duration for each proposal
- **Automatic Finalization**: Proposals are automatically finalized based on approval thresholds
- **Execution Tracking**: Track proposal execution status to prevent double-execution
- **Comprehensive Audit Trail**: Complete voting history and proposal lifecycle tracking
- **Cancellation Mechanism**: Proposals can be cancelled by proposers or contract owner

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.5
- **Epoch**: 2.5
- **Default Approval Threshold**: 51%
- **Maximum Proposal Title**: 100 characters
- **Maximum Description**: 500 characters
- **Maximum Target Company Name**: 50 characters
- **Maximum Eligible Voters per Proposal**: 100

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (for development dependencies)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AcquisitionVote
```

2. Install Clarinet (if not already installed):
```bash
# On macOS using Homebrew
brew install clarinet

# Or download from GitHub releases
# https://github.com/hirosystems/clarinet/releases
```

3. Navigate to the contract directory:
```bash
cd AcquisitionVote_contract
```

4. Install development dependencies:
```bash
npm install
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Deploy Contract

```bash
clarinet deploy --testnet
```

### Initialize Board Members

```clarity
;; Add a board member (contract owner only)
(contract-call? .AcquisitionVote add-board-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Create Acquisition Proposal

```clarity
;; Create a new acquisition proposal
(contract-call? .AcquisitionVote create-proposal
    "Acquire TechCorp"
    "Strategic acquisition of TechCorp to expand our market presence and technology capabilities"
    "TechCorp Inc"
    u50000000 ;; 50M STX acquisition value
    u1440    ;; ~10 days voting period (144 blocks/day)
    (list
        { voter: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, power: u100 }
        { voter: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, power: u75 }
        { voter: 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC, power: u50 }
    )
)
```

### Cast Vote

```clarity
;; Vote YES on proposal ID 1
(contract-call? .AcquisitionVote vote u1 true)

;; Vote NO on proposal ID 1
(contract-call? .AcquisitionVote vote u1 false)
```

### Finalize Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .AcquisitionVote finalize-proposal u1)
```

### Execute Approved Proposal

```clarity
;; Execute an approved proposal (board members only)
(contract-call? .AcquisitionVote execute-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

- **`add-board-member(member: principal)`**: Add a new board member (owner only)
- **`remove-board-member(member: principal)`**: Remove a board member (owner only)
- **`set-approval-threshold(new-threshold: uint)`**: Update minimum approval threshold (owner only)

#### Proposal Management

- **`create-proposal(...)`**: Create a new acquisition proposal (board members only)
  - `title`: Proposal title (max 100 chars)
  - `description`: Detailed description (max 500 chars)
  - `target-company`: Target company name (max 50 chars)
  - `acquisition-value`: Acquisition value in STX
  - `voting-duration`: Voting period in blocks
  - `eligible-voter-list`: List of eligible voters with voting power

- **`cancel-proposal(proposal-id: uint)`**: Cancel an active proposal (proposer or owner only)
- **`execute-proposal(proposal-id: uint)`**: Execute an approved proposal (board members only)

#### Voting Functions

- **`vote(proposal-id: uint, vote-yes: bool)`**: Cast a vote on an active proposal
- **`finalize-proposal(proposal-id: uint)`**: Finalize proposal after voting period ends

### Read-Only Functions

- **`get-proposal(proposal-id: uint)`**: Get complete proposal details
- **`get-vote(proposal-id: uint, voter: principal)`**: Get specific vote information
- **`is-board-member(member: principal)`**: Check if address is a board member
- **`get-voter-info(proposal-id: uint, voter: principal)`**: Get voter eligibility and status
- **`get-proposal-count()`**: Get total number of proposals created
- **`get-approval-threshold()`**: Get current minimum approval threshold
- **`get-proposal-results(proposal-id: uint)`**: Get detailed voting results

### Error Codes

- `u100`: Owner only operation
- `u101`: Proposal not found
- `u102`: Unauthorized access
- `u103`: Invalid vote
- `u104`: Voting period has ended
- `u105`: Voting period has not ended
- `u106`: Already voted
- `u107`: Proposal not active

## Deployment Guide

### Testnet Deployment

1. Configure your testnet environment:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Update configuration for mainnet in `settings/Mainnet.toml`
3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to add/remove board members and update approval thresholds
- **Board Members**: Can create proposals and execute approved proposals
- **Eligible Voters**: Can only vote on proposals where they are explicitly listed as eligible

### Voting Security

- **One Vote Per Voter**: Each eligible voter can only vote once per proposal
- **Immutable Votes**: Votes cannot be changed once cast
- **Time-Bound Voting**: Voting is restricted to the defined voting period
- **Weighted Voting Power**: Supports different voting weights for different stakeholders

### Proposal Security

- **Status Validation**: Proposals must be in "active" status to accept votes
- **Execution Protection**: Approved proposals can only be executed once
- **Cancellation Rights**: Only proposers or contract owner can cancel proposals

### Best Practices

1. **Thoroughly test all proposal parameters** before creation
2. **Verify eligible voter lists** to ensure proper governance
3. **Set appropriate voting durations** based on stakeholder availability
4. **Monitor proposal execution** to ensure proper implementation
5. **Regular security audits** before mainnet deployment
6. **Backup governance procedures** in case of contract issues

## Testing

Run the test suite:
```bash
clarinet test
```

For interactive testing:
```bash
clarinet console
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions, please open an issue on the project repository or contact the development team.