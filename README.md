# Tokenised Housing Cooperatives

A decentralized platform built on the Stacks blockchain that enables fractional ownership and governance of housing cooperatives through tokenization.

## Overview

This project implements a tokenised housing cooperative system that allows:

- **Fractional Ownership**: Members can own shares of housing cooperatives represented as digital tokens
- **Democratic Governance**: Token holders can vote on cooperative decisions proportional to their ownership
- **Property Management**: Track property details, maintenance, and financial contributions
- **Transparent Operations**: All transactions and governance decisions recorded on-chain

## Core Features

### Housing Cooperative Management
- Register new housing cooperatives with property details
- Track property value and maintenance requirements
- Manage cooperative membership and ownership structures

### Token-Based Ownership
- Issue cooperative shares as fungible tokens
- Enable transfer of ownership shares between members
- Track ownership distribution and voting power

### Governance System
- Create and manage proposals for cooperative decisions
- Weighted voting based on token ownership
- Transparent proposal execution and result tracking

### Financial Management
- Track member contributions and expenses
- Manage maintenance funds and reserve accounts
- Transparent financial reporting for all stakeholders

## Technical Architecture

### Smart Contracts

1. **Housing Cooperative Contract** (`housing-cooperative.clar`)
   - Manages cooperative registration and property details
   - Handles membership management and ownership tracking
   - Implements governance voting mechanisms

2. **Token Management Contract** (`cooperative-tokens.clar`)
   - Implements SIP-010 fungible token standard for cooperative shares
   - Manages token issuance and transfers
   - Tracks member balances and ownership percentages

### Key Data Structures

- **Cooperative Registry**: Stores property details, member lists, and governance parameters
- **Ownership Records**: Tracks token distribution among cooperative members
- **Proposal System**: Manages governance proposals and voting records
- **Financial Ledger**: Records contributions, expenses, and fund allocations

## Getting Started

### Prerequisites
- Node.js (v16 or higher)
- Clarinet CLI
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/johaprince77/tokenised-housing-cooperatives.git
cd tokenised-housing-cooperatives
```

2. Install dependencies:
```bash
npm install
```

3. Run syntax checks:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Registering a Housing Cooperative
Members can register a new cooperative by providing property details and initial governance parameters.

### Issuing Cooperative Shares
Initial tokens are distributed to founding members based on their financial contributions or agreed ownership structure.

### Governance Participation
Token holders can create proposals and vote on cooperative decisions such as:
- Property maintenance and improvements
- Budget allocations
- Membership changes
- Policy updates

## Security Considerations

- All financial transactions require member consensus
- Ownership transfers are logged immutably on-chain
- Governance proposals have mandatory waiting periods
- Emergency procedures for critical decisions

## Contributing

Please read our contributing guidelines before submitting pull requests or issues.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions or support, please open an issue on GitHub or contact the development team.
