# SilverEcon

A blockchain-based smart contract platform for tokenizing elderly care services on the Stacks blockchain. SilverEcon enables transparent, trackable, and efficient management of elderly care service credits through blockchain technology.

## Overview

SilverEcon is a Clarity smart contract that creates a marketplace for elderly care services by tokenizing care credits. The platform connects service requesters (families, sponsors) with registered care providers, facilitating transparent service delivery and payment through the SILVER token.

## Features

- **Tokenized Service Credits**: SIP-010 compliant fungible token (SILVER) representing care service credits
- **Service Provider Registry**: On-chain registration and reputation tracking for care providers
- **Beneficiary Management**: Register and track elderly care recipients and their sponsors
- **Service Request Marketplace**: Create, accept, and complete service requests with automatic escrow
- **Transparent Tracking**: All services and transactions recorded on-chain for accountability
- **Automated Payments**: Smart contract-based escrow ensures providers are paid upon service completion
- **Provider Ratings**: Track provider performance and service completion history

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Token Standard**: SIP-010 Fungible Token
- **Token Name**: SilverEcon Token
- **Token Symbol**: SILVER
- **Token Decimals**: 6

## Architecture

### Core Components

1. **Token System**: Fungible token implementation for service credits
2. **Service Providers**: Registry for care service providers with performance metrics
3. **Beneficiaries**: Registry linking elderly care recipients with their sponsors
4. **Service Requests**: Marketplace for creating and fulfilling care service orders

### Data Structures

#### Service Provider
```clarity
{
  registered: bool,
  services-completed: uint,
  rating: uint,
  total-tokens-earned: uint
}
```

#### Service Request
```clarity
{
  requester: principal,
  provider: (optional principal),
  service-type: (string-ascii 64),
  token-amount: uint,
  status: (string-ascii 20),
  created-at: uint,
  completed-at: (optional uint)
}
```

#### Beneficiary
```clarity
{
  sponsor: principal,
  active: bool,
  services-received: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SilverEcon
```

2. Navigate to the contract directory:
```bash
cd SilverEcon_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract integrity:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### 1. Mint Tokens (Contract Owner Only)

```clarity
(contract-call? .SilverEcon mint u1000000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### 2. Register as a Service Provider

```clarity
(contract-call? .SilverEcon register-provider)
```

### 3. Register a Beneficiary

```clarity
(contract-call? .SilverEcon register-beneficiary 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### 4. Create a Service Request

```clarity
(contract-call? .SilverEcon create-service-request "Home nursing care" u100000)
```

### 5. Accept a Service Request (Provider)

```clarity
(contract-call? .SilverEcon accept-service-request u1)
```

### 6. Complete a Service Request (Provider)

```clarity
(contract-call? .SilverEcon complete-service-request u1)
```

### 7. Cancel a Service Request (Requester)

```clarity
(contract-call? .SilverEcon cancel-service-request u1)
```

### 8. Transfer Tokens

```clarity
(contract-call? .SilverEcon transfer u50000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

## Contract Functions Documentation

### Public Functions

#### Token Management

**mint**
```clarity
(mint (amount uint) (recipient principal))
```
Mints new SILVER tokens to a specified recipient. Only callable by contract owner.

**transfer**
```clarity
(transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
```
Transfers tokens from sender to recipient with optional memo.

#### Provider Management

**register-provider**
```clarity
(register-provider)
```
Registers the transaction sender as a service provider with initial rating of 50.

#### Beneficiary Management

**register-beneficiary**
```clarity
(register-beneficiary (beneficiary-address principal))
```
Registers an elderly care recipient, linking them to the sponsor (tx-sender).

#### Service Request Lifecycle

**create-service-request**
```clarity
(create-service-request (service-type (string-ascii 64)) (token-amount uint))
```
Creates a new service request and locks tokens in escrow. Returns the service ID.

**accept-service-request**
```clarity
(accept-service-request (service-id uint))
```
Allows a registered provider to accept a pending service request.

**complete-service-request**
```clarity
(complete-service-request (service-id uint))
```
Marks a service as completed and transfers escrowed tokens to the provider.

**cancel-service-request**
```clarity
(cancel-service-request (service-id uint))
```
Cancels a pending service request and refunds tokens to the requester.

### Read-Only Functions

**get-name**
```clarity
(get-name)
```
Returns the token name: "SilverEcon Token"

**get-symbol**
```clarity
(get-symbol)
```
Returns the token symbol: "SILVER"

**get-decimals**
```clarity
(get-decimals)
```
Returns the number of decimals: 6

**get-balance**
```clarity
(get-balance (account principal))
```
Returns the token balance of an account.

**get-total-supply**
```clarity
(get-total-supply)
```
Returns the total supply of SILVER tokens.

**get-provider-info**
```clarity
(get-provider-info (provider principal))
```
Returns information about a service provider.

**get-service-request**
```clarity
(get-service-request (service-id uint))
```
Returns details of a specific service request.

**get-beneficiary-info**
```clarity
(get-beneficiary-info (beneficiary principal))
```
Returns information about a registered beneficiary.

**get-service-id-nonce**
```clarity
(get-service-id-nonce)
```
Returns the current service ID counter.

## Service Request Workflow

1. **Requester** creates a service request with token amount (tokens locked in escrow)
2. **Provider** accepts the service request (status: pending → in-progress)
3. **Provider** completes the service (tokens released from escrow to provider)
4. **Alternative**: Requester can cancel pending requests for full refund

### Service Request States

- **pending**: Service request created, awaiting provider acceptance
- **in-progress**: Provider accepted, service being delivered
- **completed**: Service delivered, tokens transferred to provider
- **cancelled**: Request cancelled by requester, tokens refunded

## Deployment Guide

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Mint initial token supply to distribution address
2. Set up service provider onboarding process
3. Configure beneficiary registration workflow
4. Implement off-chain service verification mechanisms
5. Establish governance procedures for contract owner actions

## Security Considerations

### Access Control

- **Owner-only functions**: Minting is restricted to the contract owner
- **Sender verification**: Transfers require sender to be tx-sender
- **Provider authorization**: Only registered providers can accept services
- **Service ownership**: Only assigned providers can complete their services

### Token Safety

- **Escrow mechanism**: Tokens are locked in contract during service delivery
- **Balance checks**: Insufficient balance prevents service request creation
- **Amount validation**: Zero or negative amounts are rejected
- **Refund protection**: Cancelled requests automatically refund tokens

### Known Limitations

1. **No dispute resolution**: Contract does not handle service quality disputes
2. **Rating system**: Provider ratings are initialized but not updated based on service quality
3. **Irreversible completion**: Completed services cannot be reversed or disputed on-chain
4. **No time limits**: Service requests have no expiration mechanism
5. **Single owner**: Contract uses a single owner model without multi-sig support

### Best Practices

- **Service verification**: Implement off-chain verification before calling complete-service-request
- **Provider vetting**: Establish thorough provider registration and KYC processes
- **Regular audits**: Monitor contract activity and provider performance
- **Beneficiary privacy**: Handle sensitive elderly care data off-chain
- **Token economics**: Carefully plan initial token supply and distribution

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-insufficient-balance | Insufficient token balance |
| u102 | err-invalid-amount | Invalid token amount (zero or negative) |
| u103 | err-not-authorized | Unauthorized access attempt |
| u104 | err-service-not-found | Service request ID does not exist |
| u105 | err-service-already-exists | Provider or beneficiary already registered |
| u106 | err-invalid-provider | Provider not registered |
| u107 | err-service-completed | Service already completed or cancelled |
| u108 | err-invalid-recipient | Invalid recipient address |

## Development

### Project Structure

```
SilverEcon/
├── SilverEcon_contract/
│   ├── contracts/
│   │   └── SilverEcon.clar
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   ├── tests/
│   ├── Clarinet.toml
│   └── package.json
└── README.md
```

### Testing

Run contract tests:
```bash
cd SilverEcon_contract
clarinet test
```

Run contract in console mode:
```bash
clarinet console
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

Please specify your license terms.

## Support

For questions, issues, or contributions, please open an issue in the project repository.

## Roadmap

Potential future enhancements:

- Multi-signature contract ownership
- Time-based service request expiration
- On-chain dispute resolution mechanism
- Dynamic provider rating system based on completed services
- Service quality feedback integration
- Multi-token support for different service tiers
- Emergency pause functionality
- Beneficiary service usage analytics
- Integration with external care quality verification services

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
