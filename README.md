# 🚨 Rapid Response Smart Fund

A comprehensive Clarity smart contract for managing emergency funding and rapid response initiatives on the Stacks blockchain. This contract enables transparent emergency management, automated fund distribution, and community-driven disaster response coordination.

## ⚡ Features

- **Emergency Management** 🆘: Create, verify, and track emergency situations
- **Smart Donations** 💝: Automated donation processing with reputation scoring
- **Fund Allocation** 💰: Secure STX-based fund allocation and distribution
- **Emergency Response** 🚑: Rapid response system for urgent situations
- **Organization Registry** 🏢: Verified organization management
- **Progress Tracking** 📈: Real-time funding progress and emergency status
- **Multi-priority System** ⚠️: Critical, High, Medium, Low priority levels

## 📁 Project Structure

```
rapid-response-smart-fund/
├── contracts/
│   └── rapid-response-fund.clar    # Main smart contract
├── tests/
│   └── rapid-response-fund.test.ts # TypeScript tests
├── Clarinet.toml                   # Project configuration
└── README.md                       # This file
```

## 🛠️ Installation & Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) (for testing)

### Quick Start
```bash
# Clone the repository
git clone <your-repo-url>
cd rapid-response-smart-fund

# Check contract syntax
clarinet check

# Run tests
npm install
npm test

# Start local development network
clarinet integrate
```

## 📖 Contract Functions

### Public Functions

#### Emergency Management
- `create-emergency` - Create a new emergency situation
- `verify-emergency` - Verify emergency legitimacy (owner only)
- `close-emergency` - Close completed emergencies (owner only)

#### Donation & Response
- `donate-to-emergency` - Contribute STX to verified emergencies
- `emergency-response` - Rapid response funding for urgent situations

#### Fund Management
- `allocate-funds` - Allocate funds to verified emergencies (owner only)
- `distribute-funds` - Distribute allocated funds to recipients (owner only)
- `emergency-withdraw` - Emergency fund withdrawal (owner only)

#### Administration
- `register-organization` - Register verified response organizations
- `update-min-donation` - Update minimum donation threshold

### Read-Only Functions
- `get-emergency` - Retrieve emergency details
- `get-donation` - Check donation records
- `get-donor-stats` - View donor statistics and reputation
- `get-emergency-responder` - Get responder information
- `get-fund-allocation` - Check allocation details
- `get-total-pool` - Total funds available
- `get-available-funds` - Unallocated funds
- `is-emergency-expired` - Check if emergency deadline passed
- `get-emergency-progress` - Funding progress percentage

## 🎯 Usage Examples

### Creating an Emergency
```clarity
(contract-call? .rapid-response-fund create-emergency
  "Hurricane Relief Fund"
  "Emergency funding for hurricane victims in coastal areas"
  u50000000  ;; 50 STX target
  u4         ;; CRITICAL priority
  'SP1234567890ABCDEF
  u1000      ;; Deadline in blocks
)
```

### Donating to an Emergency
```clarity
(contract-call? .rapid-response-fund donate-to-emergency
  u1         ;; Emergency ID
  u5000000   ;; 5 STX donation
)
```

### Emergency Response
```clarity
(contract-call? .rapid-response-fund emergency-response
  u1         ;; Emergency ID
  u10000000  ;; 10 STX rapid response
)
```

### Allocating Funds (Owner Only)
```clarity
(contract-call? .rapid-response-fund allocate-funds
  u1         ;; Emergency ID
  u30000000  ;; 30 STX allocation
)
```

## 📊 Emergency Status Flow

```
ACTIVE (0) → FUNDED (1) → CLOSED (2)
     ↓
  CLOSED (2)
```

## ⚠️ Priority Levels

| Level | Value | Description |
|-------|-------|-------------|
| Low | 1 | Non-urgent situations |
| Medium | 2 | Standard emergencies |
| High | 3 | Urgent response needed |
| Critical | 4 | Life-threatening situations |

## 🏆 Reputation System

Donors earn reputation points based on contribution amounts:
- **10+ STX**: 10 points
- **5-10 STX**: 5 points  
- **1-5 STX**: 2 points
- **< 1 STX**: 1 point

## 🔒 Security Features

- **Owner Controls**: Critical functions restricted to contract owner
- **Verification Required**: Emergencies must be verified before accepting donations
- **Deadline Protection**: Time-based emergency expiration
- **Fund Safety**: STX held in contract escrow until distribution
- **Minimum Donations**: Configurable minimum donation amounts
- **Status Validation**: Proper emergency state transitions

## 🧪 Testing

Run the comprehensive test suite:

```bash
npm install
npm test
```

Tests cover:
- Emergency creation and verification
- Donation processing and validation
- Fund allocation and distribution
- Organization registration
- Error handling scenarios
- Access control mechanisms

## 🚦 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 401 | ERR_UNAUTHORIZED | Access denied |
| 402 | ERR_INVALID_EMERGENCY | Invalid emergency parameters |
| 403 | ERR_INSUFFICIENT_FUNDS | Not enough funds available |
| 404 | ERR_EMERGENCY_NOT_FOUND | Emergency doesn't exist |
| 405 | ERR_ALREADY_RESPONDED | Action already completed |
| 406 | ERR_INVALID_AMOUNT | Invalid amount specified |
| 407 | ERR_EMERGENCY_CLOSED | Emergency is closed |
| 408 | ERR_NOT_VERIFIED | Emergency not verified |

## 💡 Key Benefits

- **Transparency** 🔍: All transactions and allocations on-chain
- **Speed** ⚡: Rapid fund deployment for urgent situations
- **Trust** 🛡️: Verified organizations and emergencies
- **Efficiency** 📊: Automated donation processing and tracking
- **Accountability** 📋: Complete audit trail of all fund movements
- **Community Driven** 🤝: Decentralized emergency response coordination

## 🌟 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add comprehensive tests
5. Run `clarinet check` to validate
6. Submit a pull request

## 📄 License

This project is licensed under the MIT License.

## 🤝 Support

For questions or support:
- Create an issue on GitHub
- Check the [Stacks documentation](https://docs.stacks.co/)
- Visit the [Clarinet documentation](https://docs.hiro.so/stacks/clarinet-js-sdk)

## 🚀 Deployment

Ready for deployment on:
- **Stacks Testnet**: For testing and development
- **Stacks Mainnet**: For production emergency response

---

Built with ❤️ for emergency response and disaster relief using Stacks blockchain technology.
