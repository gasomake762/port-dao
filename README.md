
## Overview

PortDAO is a decentralized autonomous organization for managing port operations with full transparency and efficiency. This smart contract enables cargo handling operations, vessel management, port worker coordination, and automated cargo fee settlements through blockchain technology.

## Features

### Core Functionality
- **Cargo Management**: Register, track, and manage cargo shipments with complete lifecycle tracking
- **Vessel Registration**: Manage vessel information and dock assignments
- **Port Worker Coordination**: Track port workers, assign tasks, and manage work completion
- **DAO Governance**: Vote on port policies, fee structures, and operational changes
- **Fee Management**: Automated cargo handling fees with transparent pricing
- **Dock Assignment**: Smart allocation of dock spaces to vessels
- **Performance Metrics**: Track worker efficiency and cargo throughput

### Key Components
1. **Cargo Operations**: Complete cargo lifecycle from registration to delivery
2. **Vessel Management**: Vessel docking, departure, and capacity tracking
3. **Worker System**: Port worker registration, task assignment, and performance tracking
4. **Governance**: Proposal creation, voting, and execution
5. **Financial Transparency**: All fees and payments tracked on-chain

## Smart Contract Structure

### Data Structures
- **Cargo**: Status, weight, owner, fees, timestamps
- **Vessels**: Capacity, dock assignment, cargo count, arrival/departure times
- **Port Workers**: Reputation, assigned tasks, completion rates
- **Proposals**: Governance proposals with voting mechanisms
- **Dock Slots**: Availability and current vessel assignments

### Main Functions
- Cargo registration and status updates
- Vessel docking and departure management
- Worker task assignment and completion
- Proposal submission and voting
- Fee calculation and payment processing
- Performance metric tracking

## Technology Stack

- **Language**: Clarity (Smart Contract Language for Stacks Blockchain)
- **Development Tool**: Clarinet
- **Blockchain**: Stacks (Bitcoin-secured)

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd port-dao

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create new contract
clarinet contract new <contract-name>

# Check contracts
clarinet check

# Open Clarinet console
clarinet console
```

## Usage

### Register Cargo
```clarity
(contract-call? .port-dao register-cargo u10000 u5000)
```

### Register Vessel
```clarity
(contract-call? .port-dao register-vessel u50000 "Container Ship Alpha")
```

### Register Port Worker
```clarity
(contract-call? .port-dao register-port-worker "John Doe")
```

### Create Governance Proposal
```clarity
(contract-call? .port-dao create-proposal "Increase cargo fee" u100)
```

## Contract Details

- **Contract Name**: port-dao
- **Language**: Clarity
- **Version**: 1.0.0
- **License**: MIT

## Security

All operations are transparent and recorded on-chain. The contract includes:
- Access control for critical functions
- Fee validation mechanisms
- State consistency checks
- Worker reputation system

## Contributing

Contributions are welcome! Please follow the standard fork-and-pull request workflow.

## License

MIT License - See LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.
