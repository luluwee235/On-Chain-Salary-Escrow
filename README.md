# 💼 On-Chain Salary Escrow

A smart contract system for milestone-based salary payments on the Stacks blockchain. Employers can securely deposit salaries that are automatically released when employees complete agreed-upon milestones.

## 🚀 Features

- **Secure Escrow**: Funds are locked in smart contracts until milestones are met
- **Milestone-Based Payments**: Salary is divided into milestones with automatic release
- **Dual Approval System**: Employees mark milestones complete, employers approve payment
- **Transparent Process**: All contract details and milestone progress are on-chain
- **Flexible Cancellation**: Employers can cancel contracts and recover remaining funds

## 📋 Contract Functions

### 🏗️ Creating Contracts

**`create-salary-contract`**
- Creates a new salary escrow contract
- Deposits total salary amount into escrow
- Divides payment across specified milestones
- Parameters: employee address, total amount, milestone count, descriptions

### ✅ Managing Milestones

**`complete-milestone`**
- Allows employees to mark milestones as completed
- Only the designated employee can call this function
- Parameters: contract ID, milestone ID

**`approve-milestone`**
- Allows employers to approve completed milestones
- Automatically transfers payment to employee upon approval
- Parameters: contract ID, milestone ID

### 🔧 Contract Management

**`cancel-contract`**
- Allows employers to cancel active contracts
- Returns remaining escrowed funds to employer
- Parameters: contract ID

### 📊 Read-Only Functions

- `get-contract`: Retrieve contract details
- `get-milestone`: Get milestone information
- `get-contract-balance`: Check remaining contract balance
- `is-employee-of-contract`: Verify employee status
- `is-employer-of-contract`: Verify employer status

## 🛠️ Usage Examples

### Creating a Salary Contract

```clarity
(contract-call? .salary-escrow create-salary-contract 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1000000
  u4
  (list "Setup development environment" 
        "Complete MVP features" 
        "Testing and bug fixes" 
        "Deploy to production"))
```

### Completing a Milestone

```clarity
(contract-call? .salary-escrow complete-milestone u1 u1)
```

### Approving Payment

```clarity
(contract-call? .salary-escrow approve-milestone u1 u1)
```

## 🔒 Security Features

- **Access Control**: Only authorized parties can perform specific actions
- **Fund Safety**: Escrowed funds are protected by smart contract logic
- **Transparent Tracking**: All milestone progress is recorded on-chain
- **Automatic Payments**: No manual intervention needed for approved milestones

## 📈 Contract Limits

- Maximum 10 milestones per contract
- Milestone descriptions limited to 256 characters
- Equal payment distribution across all milestones

## 🚦 Getting Started

1. Deploy the contract using Clarinet
2. Employers create contracts with `create-salary-contract`
3. Employees complete milestones using `complete-milestone`
4. Employers approve and release payments with `approve-milestone`
5. Track progress using read-only functions

## 💡 Use Cases

- **Freelance Projects**: Milestone-based payments for contractors
- **Employee Onboarding**: Structured salary release during probation
- **Performance Bonuses**: Merit-based compensation release
- **Project-Based Work**: Payment tied to deliverable completion

## ⚠️ Important Notes

- Funds are locked until milestones are completed and approved
- Employers should carefully define milestone criteria before contract creation
- Contract cancellation returns only remaining funds to employer
- All transactions are irreversible once confirmed on-chain
```

**Git Commit Message:**
```
feat: implement milestone-based salary escrow smart contract with dual approval system
```

**GitHub Pull Request Title:**
```
🚀 Add On-Chain Salary Escrow MVP with Milestone-Based Payments
```

**GitHub Pull Request Description:**
```
## 📋 Summary
Implements a complete salary escrow system allowing employers to deposit salaries that are released based on milestone completion.

## ✨ What's Added
- **Smart Contract**: Complete Clarity implementation with 150+ lines
- **Milestone System**: Up to 10 milestones per contract with custom descriptions  
- **Dual Approval**: Employee completion + employer approval workflow
- **Security Features**: Access control, fund protection, and transparent tracking
- **Management Tools**: Contract creation, cancellation, and balance checking
- **Documentation**: Comprehensive README with usage examples

## 🔧 Key Features
- Secure fund escrow with automatic milestone-based release
- Flexible contract management with cancellation options
- Read-only functions for contract monitoring and verification
- Error handling for all edge cases and unauthorized access

## 🧪 Ready for Testing
All functions are implemented and ready for Clarinet testing and deployment.
