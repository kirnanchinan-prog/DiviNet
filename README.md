## Overview

DiviNet is a smart contract system for automatically distributing company profits as dividends to shareholders on the blockchain. The system tracks shareholdings, calculates dividend allocations, and enables automated profit distribution with full transparency and immutability.

## Features

- **Shareholder Management**: Register and manage company shareholders
- **Share Allocation**: Track individual shareholdings and ownership percentages
- **Profit Distribution**: Automatically calculate and distribute dividends based on shareholdings
- **Dividend Claims**: Allow shareholders to claim their allocated dividends
- **Company Controls**: Administrative functions for company management
- **Transparency**: Full on-chain visibility of all dividend distributions

## Core Components

### Shareholder Registry
- Register new shareholders with their wallet addresses
- Track individual share ownership
- Calculate ownership percentages

### Dividend Pool
- Accept company profit deposits
- Track total available dividends
- Calculate per-share dividend amounts

### Distribution System
- Automatic dividend allocation to all shareholders
- Individual claim mechanisms
- Distribution history tracking

## Smart Contract Functions

### Administrative Functions
- `initialize-company`: Set up the dividend system
- `add-shareholder`: Register new shareholders
- `update-shares`: Modify shareholder allocations
- `deposit-profits`: Add company profits to dividend pool

### Shareholder Functions
- `claim-dividend`: Claim allocated dividend payments
- `get-shareholding`: Check individual share ownership
- `get-dividend-balance`: View claimable dividend amount

### Query Functions
- `get-total-shares`: View total company shares
- `get-dividend-pool`: Check available dividend pool
- `get-company-info`: Access company details

## Usage

1. **Initialize**: Deploy contract and set up company parameters
2. **Register Shareholders**: Add all shareholders with their allocations
3. **Deposit Profits**: Company deposits profits for dividend distribution
4. **Auto-Distribution**: System automatically calculates dividends per share
5. **Claim Process**: Shareholders claim their allocated dividends

## Security Features

- **Access Control**: Only authorized company addresses can manage system
- **Share Validation**: Ensures total shares don't exceed 100%
- **Dividend Protection**: Prevents double-claiming of dividends
- **Immutable Records**: All transactions permanently recorded on blockchain

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Uses STX for dividend payments
- Transparent and auditable operations

## Getting Started

1. Clone this repository
2. Install Clarinet development environment
3. Deploy contract to testnet/mainnet
4. Initialize company parameters
5. Begin registering shareholders

## Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## License

Open source - MIT License