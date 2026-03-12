A blockchain-based system for registering and timestamping creative works to establish proof of ownership and creation date. This smart contract allows creators to permanently record their intellectual property on the blockchain, providing immutable evidence of authorship.

## Overview

The Digital Copyright Registry enables creators to:
- Register creative works with unique identifiers
- Timestamp ownership claims on the blockchain
- Store metadata about their creative works
- Transfer copyright ownership between parties
- Revoke or update registration status
- Query registration history and ownership records

## Features

### Core Functionality
- **Work Registration**: Register creative works with title, description, content hash, and category
- **Ownership Tracking**: Maintain immutable ownership records with blockchain timestamps
- **Metadata Storage**: Store comprehensive information about registered works
- **Transfer System**: Enable secure transfer of copyright ownership
- **Status Management**: Update registration status (active, revoked, disputed)
- **Query Interface**: Retrieve registration details and verify ownership

### Data Integrity
- Content hash verification using SHA-256
- Blockchain timestamp for creation proof
- Unique registration IDs
- Immutable historical records

## Contract Architecture

### Data Structures
- **Registrations Map**: Stores complete work registration details
- **Owner Registry**: Maps work IDs to current owners
- **Content Hash Index**: Prevents duplicate registrations
- **Category Organization**: Categorizes works by type
- **Transfer History**: Tracks ownership changes

### Registration Categories
- Literature (books, articles, poetry)
- Visual Arts (paintings, photographs, illustrations)
- Music (compositions, recordings)
- Film (videos, movies, documentaries)
- Software (code, applications)
- Other creative works

## Usage

### Registering a Work
```clarity
(contract-call? .copyright-registry register-work 
  "My Novel Title" 
  "A compelling story about..."
  0x1234... 
  "literature")
```

### Transferring Ownership
```clarity
(contract-call? .copyright-registry transfer-ownership 
  u1 
  'ST2NEWOWNER...)
```

### Querying Registration
```clarity
(contract-call? .copyright-registry get-registration u1)
```

## Development

### Prerequisites
- Clarinet CLI
- Clarity smart contract knowledge
- Understanding of blockchain concepts

### Setup
```bash
clarinet check
clarinet test
```

### Testing
Run the test suite to verify all functionality:
```bash
clarinet test
```

## Security Considerations

- Only the original registrant can transfer ownership
- Content hashes are unique and cannot be duplicated
- All registration data is immutable once recorded
- Owner verification required for sensitive operations

## License

This project is open source and available for use in copyright protection systems.
