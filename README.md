# 🗳️ Decentralized Voting System

A transparent, tamper-proof blockchain-based voting system built on Stacks using Clarity smart contracts. Perfect for governments, organizations, and communities seeking secure digital elections.

## ✨ Features

- 🔐 **Secure Voting**: Blockchain-based tamper-proof voting system
- 👥 **Voter Registration**: Controlled voter registration by election creators
- 📊 **Real-time Results**: Transparent vote counting and results
- ⏰ **Time-bound Elections**: Configurable election duration with block-based timing
- 🏆 **Multiple Candidates**: Support for multiple candidates per election
- 🔍 **Full Transparency**: All votes and results are publicly verifiable

## 🚀 Quick Start

### Prerequisites

```bash
clarinet --version
```

### Installation

```bash
git clone <repository-url>
cd decentralized-voting-system
clarinet check
```

## 📖 Usage Guide

### 1. Create an Election

```clarity
(contract-call? .decentralized-voting-system create-election 
  "Presidential Election 2024" 
  "Annual presidential election for our organization" 
  u1000) ;; Duration in blocks
```

### 2. Add Candidates

```clarity
(contract-call? .decentralized-voting-system add-candidate 
  u1 ;; election-id
  "Alice Johnson" 
  "Experienced leader with 10 years in management")
```

### 3. Register Voters

```clarity
(contract-call? .decentralized-voting-system register-voter 
  u1 ;; election-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM) ;; voter address
```

### 4. Cast Votes

```clarity
(contract-call? .decentralized-voting-system cast-vote 
  u1 ;; election-id
  u1) ;; candidate-id
```

### 5. View Results

```clarity
(contract-call? .decentralized-voting-system get-election-results u1)
```

## 🔧 Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `create-election` | Create a new election | title, description, duration-blocks |
| `add-candidate` | Add candidate to election | election-id, name, description |
| `register-voter` | Register voter for election | election-id, voter-address |
| `cast-vote` | Cast vote for candidate | election-id, candidate-id |
| `end-election` | End election (after end-block) | election-id |

### Read-Only Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `get-election` | Get election details | election-id |
| `get-candidate` | Get candidate information | election-id, candidate-id |
| `get-voter-status` | Check if voter has voted | election-id, voter-address |
| `is-voter-registered` | Check voter registration | election-id, voter-address |
| `get-election-results` | Get complete election results | election-id |

## 🛡️ Security Features

- ✅ **One Vote Per Person**: Prevents double voting
- ✅ **Voter Registration**: Only registered voters can participate
- ✅ **Time Constraints**: Elections have defined start/end blocks
- ✅ **Creator Controls**: Only election creators can manage their elections
- ✅ **Immutable Records**: All votes are permanently recorded on blockchain

## 📊 Election Lifecycle

1. **Creation** 📝 - Election creator sets up election with title, description, and duration
2. **Setup** ⚙️ - Add candidates and register eligible voters
3. **Voting** 🗳️ - Registered voters cast their votes within the time window
4. **Results** 📈 - Real-time vote counting with transparent results
5. **Completion** ✅ - Election automatically ends after specified duration

## 🧪 Testing

```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🌟 Support

If you find this project helpful, please give it a star! ⭐

---

Built with ❤️ using Stacks and Clarity
```

**Git Commit Message:**
```
feat: implement decentralized voting system MVP with secure blockchain-based elections
```

**GitHub Pull Request Title:**
```
🗳️ Add Decentralized Voting System MVP - Secure Blockchain Elections
```

**GitHub Pull Request Description:**
```
## 🗳️ Decentralized Voting System MVP

This PR introduces a complete decentralized voting system built on Stacks blockchain using Clarity smart contracts.

### ✨ Features Added
- **Election Management**: Create and manage time-bound elections
- **Candidate Registration**: Add multiple candidates per election  
- **Voter Registration**: Controlled voter registration system
- **Secure Voting**: One-vote-per-person with tamper-proof recording
- **Real-time Results**: Transparent vote counting and results display
- **Access Controls**: Creator-only election management permissions

### 🔧 Technical Implementation
- Complete Clarity smart contract (150+ lines)
- Comprehensive error handling with custom error codes
- Block-based timing system for election duration
- Secure data structures using Clarity maps
- Read-only functions for transparent result querying

### 📚 Documentation
- Detailed README with usage instructions
- Function reference table
- Security features overview
- Complete setup and testing guide

### 🧪 Ready for Testing
- All functions are syntactically valid
- Proper error handling throughout
- Clean, production-ready code structure

Perfect for governments, organizations, and communities seeking transparent, secure digital voting solutions.
