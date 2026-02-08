FundRelief is a decentralized autonomous organization (DAO) built on the Stacks blockchain that enables transparent, verified crowdfunding campaigns for humanitarian aid and relief efforts. The platform ensures accountability through multi-stage verification, milestone-based fund releases, and community governance.

## Overview

FundRelief addresses the trust gap in humanitarian crowdfunding by leveraging blockchain transparency and DAO governance mechanisms. Campaign organizers must go through verification processes, donors can track fund utilization in real-time, and the community votes on fund releases based on milestone achievements.

## Core Features

### Campaign Management
- **Verified Campaign Creation**: Organizers submit campaigns with detailed information, funding goals, and milestones
- **Multi-tier Verification**: Admin verification system ensures campaign legitimacy before activation
- **Flexible Duration**: Time-bound campaigns with automatic closure mechanisms
- **Milestone Tracking**: Break large goals into verifiable checkpoints

### Donation System
- **Direct STX Contributions**: Seamless donation flow using native Stacks tokens
- **Donor Records**: Transparent tracking of all contributions per campaign
- **Refund Capability**: Automatic refunds for failed or fraudulent campaigns

### DAO Governance
- **Community Voting**: Token-weighted voting on fund release approvals
- **Milestone Verification**: Community validates achievement of campaign milestones
- **Emergency Pause**: Safety mechanism to halt suspicious campaigns
- **Admin Controls**: Designated administrators manage verification and oversight

### Fund Distribution
- **Escrow Model**: All donations held in contract until milestones are met
- **Partial Releases**: Funds released incrementally as milestones are achieved
- **Withdrawal Protection**: Multiple checks before organizers can access funds

## Technical Architecture

### Data Structures
- Campaign registry with comprehensive metadata
- Donation ledger for contribution tracking
- Milestone mapping for progress monitoring
- Vote records for governance decisions
- Admin and verification status management

### Security Features
- Owner-only administrative functions
- Campaign status validation on all operations
- Balance verification before withdrawals
- Voting period enforcement
- Duplicate vote prevention

### Constants & Error Handling
- Predefined campaign statuses (pending, active, completed, cancelled, paused)
- Comprehensive error codes for debugging
- Minimum funding thresholds
- Voting duration parameters

## Smart Contract Functions

### Public Functions
- `create-campaign`: Submit new relief campaign with goals and timeline
- `donate-to-campaign`: Contribute STX to active campaigns
- `submit-milestone-proof`: Organizers provide evidence of milestone completion
- `vote-on-milestone`: Community members vote to approve milestone achievement
- `withdraw-funds`: Organizers claim released funds after milestone approval
- `pause-campaign`: Emergency pause for suspicious activity
- `cancel-campaign`: Admin cancellation with refund processing
- `claim-refund`: Donors retrieve funds from cancelled campaigns

### Read-Only Functions
- `get-campaign-details`: Retrieve full campaign information
- `get-donation-amount`: Check specific donor contribution
- `get-total-raised`: View total funds raised for campaign
- `get-milestone-status`: Check progress on specific milestones
- `get-vote-count`: View voting results for milestone decisions

## Use Cases

1. **Natural Disaster Relief**: Communities affected by earthquakes, floods, or hurricanes can create verified campaigns to receive direct aid
2. **Medical Emergency Funding**: Individuals or organizations raising funds for medical treatments with milestone-based releases
3. **Community Development**: Infrastructure projects with multiple phases requiring incremental funding
4. **Refugee Support**: Long-term aid campaigns with ongoing verification of fund utilization

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation
```bash
# Navigate to project directory
cd fund-relief

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Deployment
```bash
# Test on devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet deploy
```

## Project Structure
```
fund-relief/
├── contracts/
│   └── fund-relief.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All campaigns require admin verification before accepting donations
- Funds remain in escrow until community votes approve milestone completion
- Emergency pause functionality prevents withdrawal during investigation
- Refund mechanism protects donors from fraudulent campaigns
- Admin privileges limited to verification and safety functions

## Future Enhancements

- Multi-signature approval for large withdrawals
- Reputation system for campaign organizers
- Integration with external verification services
- Mobile application for easier donation tracking
- Automated compliance reporting

## Contributing

This is a demonstration project. For production use, additional auditing and security reviews are recommended.

## License

MIT License - See LICENSE file for details
