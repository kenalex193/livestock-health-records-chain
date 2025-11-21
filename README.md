# Livestock Health Records Chain

A decentralized blockchain solution for maintaining immutable health records of livestock, ensuring transparency and traceability in animal healthcare management.

## Overview

The Livestock Health Records Chain is an immutable record system designed to track vaccinations, treatments, and health status of livestock using blockchain technology. This system provides farmers, veterinarians, and supply chain stakeholders with a reliable, tamper-proof record of animal health history.

## Key Features

- **Immutable Health Records**: All health events are permanently recorded on-chain
- **Unique Animal Identity**: Each animal receives a blockchain-based unique identifier
- **Veterinary Activity Logging**: Complete audit trail of all medical interventions
- **Health Status Tracking**: Real-time monitoring of animal health conditions
- **Transparency**: All stakeholders can verify animal health history

## System Architecture

### Smart Contracts

#### 1. Animal ID Registry (`animal-id-registry.clar`)
Manages the registration and tracking of unique animal identities on the blockchain.

**Key Functions:**
- Register new animals with unique identifiers
- Link animals to owners
- Track animal metadata (species, breed, birth date)
- Query animal information

#### 2. Health Event Logger (`health-event-logger.clar`)
Records all veterinary activities and health updates in an immutable manner.

**Key Functions:**
- Log vaccinations with details and dates
- Record treatments and medications
- Document health checkups and diagnoses
- Track health status changes
- Maintain complete health history per animal

## Use Cases

1. **Farm Management**: Track health records across entire livestock populations
2. **Veterinary Services**: Document all medical interventions with timestamps
3. **Supply Chain**: Verify health status for buyers and regulators
4. **Compliance**: Meet regulatory requirements with auditable records
5. **Insurance**: Provide verifiable health history for livestock insurance claims

## Benefits

- **Trust**: Blockchain immutability ensures records cannot be altered
- **Traceability**: Complete history from birth to market
- **Efficiency**: Reduced paperwork and manual record-keeping
- **Data Integrity**: Cryptographic verification of all records
- **Accessibility**: Authorized parties can access records anywhere, anytime

## Technical Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Data Storage**: On-chain immutable storage

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Stacks wallet for deployment

### Installation
```bash
git clone <repository-url>
cd livestock-health-records-chain
npm install
```

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to Stacks testnet or mainnet using Clarinet deployment tools.

## Contract Interactions

### Registering an Animal
```clarity
(contract-call? .animal-id-registry register-animal 
  u12345 
  "Holstein" 
  "Cow" 
  u20230101)
```

### Logging a Health Event
```clarity
(contract-call? .health-event-logger log-vaccination 
  u12345 
  "Rabies Vaccine" 
  u20231215)
```

## Security Considerations

- All write operations require authenticated principals
- Animal ownership is verified before updates
- Health records are append-only (no deletions)
- Access control enforced at contract level

## Future Enhancements

- Integration with IoT sensors for automated health monitoring
- Mobile app for veterinarians and farmers
- Cross-chain compatibility for broader adoption
- AI-powered health analytics and predictions

## Contributing

Contributions are welcome! Please follow the standard pull request process.

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue in the repository.

---

**Built with Clarity on Stacks Blockchain**
