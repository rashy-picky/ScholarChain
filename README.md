# ScholarChain

A decentralized protocol for tracking academic achievements and allocating grants to scholars on the Stacks blockchain.

## Overview

ScholarChain is a smart contract system that enables transparent tracking of academic achievements, reputation-based grant distribution, and verifiable credentials for scholars. The protocol allows institutions and organizations to create grant programs, while scholars can submit achievements, build reputation, and receive funding based on their verified accomplishments.

## Features

- **Scholar Registration**: Decentralized registration system for academic participants
- **Achievement Tracking**: Submit and track academic achievements with point-based scoring
- **Verification System**: Authorized verifiers can validate submitted achievements
- **Reputation Scoring**: Automated reputation calculation based on verified achievements
- **Grant Management**: Create and manage grant programs with customizable eligibility criteria
- **Fund Allocation**: Distribute grants to eligible scholars based on reputation thresholds
- **Claim Mechanism**: Scholars can claim allocated grants directly to their wallets
- **Access Control**: Role-based permissions for contract owner and authorized verifiers

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Token Standard**: STX (native Stacks token for grant distribution)

## Architecture

### Data Structures

**Scholars Map**
- Profile information including registration status
- Total achievements count
- Reputation score (cumulative points from verified achievements)
- Total grants received

**Achievements Map**
- Title and description (up to 100 and 500 characters respectively)
- Verification status and verifier identity
- Point value and timestamp
- Indexed by scholar address and achievement ID

**Grants Map**
- Grant program details and funding information
- Minimum reputation requirements
- Maximum allocation limits per scholar
- Active status and creator information

**Grant Allocations Map**
- Amount allocated to each scholar
- Claim status tracking
- Allocation timestamp

### Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Insufficient funds
- `u104`: Unauthorized access
- `u105`: Invalid amount
- `u106`: Grant closed
- `u107`: Already claimed

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js and npm (for testing and deployment scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ScholarChain
```

2. Install dependencies:
```bash
cd ScholarChain_contract
npm install
```

3. Verify the contract compiles:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Scholars

**1. Register as a Scholar**
```clarity
(contract-call? .ScholarChain register-scholar)
```

**2. Submit an Achievement**
```clarity
(contract-call? .ScholarChain submit-achievement
  "Published Research Paper"
  "Research on blockchain scalability published in peer-reviewed journal"
  u100)
```

**3. Claim an Allocated Grant**
```clarity
(contract-call? .ScholarChain claim-grant u0)
```

### For Verifiers

**Verify a Scholar's Achievement**
```clarity
(contract-call? .ScholarChain verify-achievement
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u0)
```

### For Grant Creators

**1. Create a Grant Program**
```clarity
(contract-call? .ScholarChain create-grant
  "Research Excellence Grant 2024"
  "Supporting outstanding research contributions in computer science"
  u1000000
  u500
  u50000)
```

**2. Allocate Grant to a Scholar**
```clarity
(contract-call? .ScholarChain allocate-grant
  u0
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u50000)
```

**3. Close a Grant Program**
```clarity
(contract-call? .ScholarChain close-grant u0)
```

### For Contract Owner

**1. Add Authorized Verifier**
```clarity
(contract-call? .ScholarChain add-verifier
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**2. Remove Authorized Verifier**
```clarity
(contract-call? .ScholarChain remove-verifier
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Scholar Management

**`register-scholar`**
- Description: Register a new scholar in the system
- Parameters: None (uses tx-sender)
- Returns: `(response bool uint)`
- Access: Public

**`submit-achievement`**
- Description: Submit an academic achievement for verification
- Parameters:
  - `title`: Achievement title (string-ascii 100)
  - `description`: Achievement description (string-ascii 500)
  - `points`: Point value for the achievement (uint)
- Returns: `(response uint uint)` - Returns achievement ID on success
- Access: Registered scholars only

**`verify-achievement`**
- Description: Verify a submitted achievement
- Parameters:
  - `scholar`: Principal address of the scholar (principal)
  - `achievement-id`: ID of the achievement to verify (uint)
- Returns: `(response bool uint)`
- Access: Authorized verifiers and contract owner only

#### Grant Management

**`create-grant`**
- Description: Create a new grant program with STX funding
- Parameters:
  - `name`: Grant program name (string-ascii 100)
  - `description`: Grant description (string-ascii 500)
  - `total-amount`: Total STX amount for the grant (uint)
  - `min-reputation`: Minimum reputation score required (uint)
  - `max-allocation`: Maximum STX per scholar (uint)
- Returns: `(response uint uint)` - Returns grant ID on success
- Access: Public (requires STX transfer)

**`allocate-grant`**
- Description: Allocate grant funds to an eligible scholar
- Parameters:
  - `grant-id`: ID of the grant program (uint)
  - `scholar`: Principal address of the scholar (principal)
  - `amount`: Amount to allocate (uint)
- Returns: `(response bool uint)`
- Access: Grant creator or contract owner

**`claim-grant`**
- Description: Claim allocated grant funds
- Parameters:
  - `grant-id`: ID of the grant program (uint)
- Returns: `(response uint uint)` - Returns claimed amount
- Access: Scholars with allocations

**`close-grant`**
- Description: Close a grant program (no new allocations)
- Parameters:
  - `grant-id`: ID of the grant program (uint)
- Returns: `(response bool uint)`
- Access: Grant creator or contract owner

#### Access Control

**`add-verifier`**
- Description: Authorize a new verifier
- Parameters:
  - `verifier`: Principal address to authorize (principal)
- Returns: `(response bool uint)`
- Access: Contract owner only

**`remove-verifier`**
- Description: Remove verifier authorization
- Parameters:
  - `verifier`: Principal address to deauthorize (principal)
- Returns: `(response bool uint)`
- Access: Contract owner only

### Read-Only Functions

**`get-scholar`**
- Description: Retrieve scholar profile data
- Parameters: `scholar` (principal)
- Returns: Scholar profile or none

**`get-achievement`**
- Description: Retrieve achievement details
- Parameters: `scholar` (principal), `achievement-id` (uint)
- Returns: Achievement data or none

**`get-grant`**
- Description: Retrieve grant program details
- Parameters: `grant-id` (uint)
- Returns: Grant data or none

**`get-allocation`**
- Description: Retrieve grant allocation for a scholar
- Parameters: `grant-id` (uint), `scholar` (principal)
- Returns: Allocation data or none

**`is-verifier-authorized`**
- Description: Check if an address is an authorized verifier
- Parameters: `verifier` (principal)
- Returns: Boolean authorization status

**`get-total-grants`**
- Description: Get total number of grants created
- Returns: Total grant count (uint)

**`get-total-scholars`**
- Description: Get total number of registered scholars
- Returns: Total scholar count (uint)

**`get-scholar-achievement-count`**
- Description: Get number of achievements submitted by a scholar
- Parameters: `scholar` (principal)
- Returns: Achievement count (uint)

**`get-contract-owner`**
- Description: Get the contract owner address
- Returns: Owner principal address

## Deployment Guide

### Devnet Deployment

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and update mainnet configuration in `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Smart Contract Security

- **Immutable Owner**: Contract owner is set at deployment and cannot be changed
- **Access Control**: Critical functions are protected with role-based permissions
- **Reentrancy Protection**: Clarity's design prevents reentrancy attacks
- **Integer Overflow**: Clarity uses safe arithmetic operations
- **Input Validation**: All functions validate inputs before state changes

### Best Practices

1. **Verifier Trust**: Only add trusted entities as authorized verifiers
2. **Grant Funding**: Ensure sufficient STX balance before creating grants
3. **Reputation Thresholds**: Set appropriate minimum reputation scores for grants
4. **Max Allocations**: Configure reasonable maximum allocation limits
5. **Achievement Points**: Establish clear guidelines for point values
6. **Regular Audits**: Periodically review verifier authorizations and active grants

### Known Limitations

- Achievement titles limited to 100 ASCII characters
- Achievement descriptions limited to 500 ASCII characters
- Scholars cannot edit submitted achievements after submission
- Grant funds are locked in contract until claimed by scholars
- No partial claims - scholars must claim full allocated amount
- Closed grants cannot be reopened

### Audit Recommendations

Before mainnet deployment, consider:
- Third-party security audit of the smart contract
- Testing with diverse edge cases and attack vectors
- Gas optimization analysis
- Integration testing with frontend applications
- Load testing with high transaction volumes

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is provided as-is for educational and development purposes.

## Support

For issues, questions, or contributions, please use the project's issue tracker or contact the development team.

---

**Version**: 1.0.0
**Last Updated**: 2024
**Clarity Version**: 3
