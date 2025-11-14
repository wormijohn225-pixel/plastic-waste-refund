
A blockchain-based solution for incentivizing proper plastic waste recycling through crypto-backed deposits and refunds.

## Overview

This smart contract manages a deposit-refund system where users pay a deposit when purchasing plastic products or containers. When they return the plastic waste to authorized recycling centers, they receive their deposit back plus potential rewards. The system tracks waste collection, validates recycling events, and manages the deposit pool transparently on the blockchain.

## Core Features

### Deposit Management
- Users register deposits when purchasing items with plastic packaging
- Each deposit is tied to a unique waste item identifier
- Deposits are held in the contract until proper recycling is confirmed

### Recycling Verification
- Authorized recycling centers can verify and process returned waste
- Multiple verification levels for different waste types and conditions
- Automatic refund processing upon successful verification

### Reward System
- Bonus rewards for early recycling or high-quality sorted waste
- Recycling center performance tracking and reputation scores
- Statistical tracking of recycling rates and environmental impact

### Administrative Controls
- Owner can add/remove authorized recycling centers
- Configurable deposit amounts and reward rates
- Emergency pause functionality for system maintenance

## Contract Architecture

### Data Structures
- **waste-deposits**: Maps waste IDs to deposit details
- **user-stats**: Tracks individual recycling performance
- **recycling-centers**: Registry of authorized verification centers
- **system-stats**: Global metrics for the entire system

### Key Functions
- `register-deposit`: Create new waste deposit entry
- `verify-recycling`: Recycling center confirms waste processing
- `claim-refund`: User retrieves deposit and rewards
- `register-center`: Admin adds new recycling facility
- `update-rates`: Adjust deposit and reward parameters

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation
```bash
npm install
```

### Testing
```bash
clarinet check
clarinet test
```

## Usage Example

1. User purchases item and registers deposit
2. User collects and delivers waste to recycling center
3. Recycling center verifies and processes waste
4. User claims refund plus any earned rewards
5. System updates statistics and reputation scores

## Environmental Impact

This system creates economic incentives for proper plastic waste management, reducing environmental pollution while providing measurable blockchain-based tracking of recycling efforts.

## License

MIT
