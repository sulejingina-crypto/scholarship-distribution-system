
A blockchain-based smart contract system that automates scholarship fund distribution based on verifiable student attendance records and academic performance metrics.

## Overview

This system provides a transparent and automated mechanism for distributing scholarship funds to eligible students. Funds are released incrementally based on verified attendance patterns and academic results, ensuring accountability and fair distribution.

## Core Features

### Student Management
- Register students with unique identifiers and wallet addresses
- Track enrollment status and eligibility criteria
- Maintain comprehensive student profiles with metadata

### Attendance Tracking
- Record daily attendance with timestamp verification
- Calculate attendance percentages automatically
- Set minimum attendance thresholds for fund eligibility
- Support for excused and unexcused absences

### Academic Performance Monitoring
- Record test scores, assignments, and final grades
- Calculate weighted grade point averages
- Set minimum performance requirements for disbursement
- Track multiple assessment types per student

### Scholarship Fund Management
- Create scholarship pools with defined total amounts
- Set distribution rules and eligibility criteria
- Support multiple active scholarship programs
- Track total allocated vs. distributed amounts

### Automated Disbursement
- Calculate eligible disbursement amounts based on performance metrics
- Release funds automatically when criteria are met
- Prevent double disbursement with built-in safeguards
- Maintain audit trail of all transactions

### Administrative Controls
- Multi-role permission system (administrators, instructors, auditors)
- Emergency pause functionality
- Adjustable parameters for attendance and grade thresholds
- Comprehensive reporting capabilities

## How It Works

1. **Setup Phase**: Administrators create scholarship pools and define eligibility criteria
2. **Enrollment**: Students register with their wallet addresses and personal information
3. **Tracking Period**: Instructors record attendance and academic performance throughout the term
4. **Evaluation**: System calculates eligibility based on attendance percentage and GPA
5. **Disbursement**: Qualifying students automatically receive their allocated funds
6. **Audit**: All transactions remain permanently recorded on the blockchain

## Key Parameters

- **Minimum Attendance Rate**: Configurable percentage (default: 75%)
- **Minimum GPA**: Configurable grade requirement (default: 2.5/4.0)
- **Disbursement Frequency**: Term-based, semester-based, or milestone-based
- **Fund Allocation Method**: Equal distribution or merit-based weighting

## Security Features

- Role-based access control preventing unauthorized modifications
- Immutable attendance and grade records once submitted
- Prevention of duplicate disbursements
- Transparent audit trail for all fund movements
- Contract owner controls for emergency situations

## Technical Stack

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Testing Framework**: Clarinet Test Harness

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone the repository
cd scholarship-distribution-system

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet deploy
```

## Contract Functions

### Public Functions
- `register-student`: Enroll a new student
- `record-attendance`: Log daily attendance
- `submit-grade`: Record academic performance
- `calculate-eligibility`: Determine disbursement qualification
- `disburse-funds`: Release scholarship funds to eligible student
- `create-scholarship-pool`: Establish new fund pool

### Read-Only Functions
- `get-student-info`: Retrieve student profile
- `get-attendance-rate`: Calculate attendance percentage
- `get-gpa`: Retrieve current grade point average
- `check-eligibility`: Verify disbursement eligibility
- `get-scholarship-balance`: Check remaining pool funds
- `get-total-disbursed`: View total funds distributed

## Use Cases

- University scholarship programs
- Corporate training sponsorships
- Educational grants with performance requirements
- Merit-based financial aid distribution
- Attendance-based stipend programs

## License

MIT License

## Contributing

Contributions welcome. Please ensure all tests pass before submitting pull requests.
