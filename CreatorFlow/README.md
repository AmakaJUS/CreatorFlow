# CreatorFlow 🎨

**A decentralized royalty management protocol for NFT creators on Stacks**

CreatorFlow enables NFT creators to automatically track, manage, and receive royalties from secondary sales. Built with Clarity smart contracts on the Stacks blockchain, it provides transparent, trustless royalty distribution with comprehensive analytics.

## Features

### 🎯 Core Functionality
- **Automatic Royalty Distribution** - Set royalty percentages (up to 50%) for your NFT collections
- **Creator Profiles** - Track total earnings, sales volume, and performance metrics
- **Revenue Splits** - Configure multi-party revenue sharing for collaborative works
- **Sale History** - Complete on-chain record of all sales and royalty payments
- **Platform Fee Management** - Transparent, adjustable platform fees (default 2.5%)

### 📊 Analytics & Tracking
- Real-time earnings tracking per creator
- Total sales volume per collection
- Historical royalty payment records
- Split payment verification

### 🔒 Security Features
- Ownership validation for royalty configurations
- Percentage validation (prevents invalid splits)
- On-chain verification of all transactions
- Immutable payment history

## Smart Contract Overview

### Key Functions

#### For Creators
```clarity
;; Register as a creator
(register-creator)

;; Set royalty percentage for your NFT collection
(set-royalty-config (nft-contract principal) (royalty-percentage uint))

;; Create revenue split for collaborative works
(create-split (nft-contract principal) (recipients (list 10 principal)) (percentages (list 10 uint)))
```

#### For Marketplaces
```clarity
;; Process sale and distribute royalties automatically
(process-sale (nft-contract principal) (price uint) (buyer principal))
```

#### Read-Only Functions
```clarity
;; Get creator statistics
(get-creator-stats (creator principal))

;; Get royalty configuration
(get-royalty-config (nft-contract principal))

;; Get split configuration
(get-split-config (nft-contract principal) (split-id uint))

;; Calculate royalty amount
(calculate-royalty (price uint) (royalty-percentage uint))
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For testnet/mainnet deployment
- Node.js 16+ (for frontend development)

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/AmakaJUS/creatorflow.git
cd creatorflow
```

2. **Install Clarinet**
```bash
# macOS
brew install clarinet

# Linux/WSL
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz -o clarinet.tar.gz
tar -xzf clarinet.tar.gz
```

3. **Initialize the project**
```bash
clarinet integrate
```

### Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

### Deployment

#### Testnet
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

#### Mainnet
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

## Usage Examples

### Example 1: Basic Royalty Setup

```clarity
;; Creator registers
(contract-call? .creatorflow register-creator)

;; Set 10% royalty for NFT collection
(contract-call? .creatorflow set-royalty-config 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-nft-collection 
    u1000) ;; 1000 basis points = 10%
```

### Example 2: Revenue Split Configuration

```clarity
;; Create a 3-way split: 50% / 30% / 20%
(contract-call? .creatorflow create-split 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.collaborative-nft
    (list 'ST1... 'ST2... 'ST3...)
    (list u5000 u3000 u2000))
```

### Example 3: Processing a Sale

```clarity
;; Marketplace processes sale and distributes royalties
(contract-call? .creatorflow process-sale 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-nft-collection
    u1000000 ;; Price in microSTX (1 STX)
    'ST2...) ;; Buyer address
```

## Data Structures

### Creator Profile
```clarity
{
    total-earned: uint,      ;; Total royalties earned (microSTX)
    total-sales: uint,       ;; Number of sales
    active: bool             ;; Account status
}
```

### Royalty Configuration
```clarity
{
    creator: principal,           ;; Creator's address
    royalty-percentage: uint,     ;; In basis points (10000 = 100%)
    total-volume: uint,           ;; Total sales volume
    total-royalties: uint         ;; Total royalties paid
}
```

### Split Configuration
```clarity
{
    recipients: (list 10 principal),  ;; Up to 10 recipients
    percentages: (list 10 uint),      ;; Corresponding percentages
    active: bool                      ;; Split status
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-unauthorized` | Unauthorized access |
| u103 | `err-invalid-percentage` | Invalid percentage value |
| u104 | `err-already-exists` | Resource already exists |
| u105 | `err-invalid-split` | Invalid split configuration |

## Roadmap

- [ ] Multi-token support (SIP-009, SIP-010)
- [ ] Advanced analytics dashboard
- [ ] Automated dispute resolution
- [ ] Cross-chain royalty tracking
- [ ] Batch payment processing
- [ ] Subscription-based royalty models
- [ ] Integration with major Stacks NFT marketplaces

## Contributing

We welcome contributions! 

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request