# Hospital Pharmacy Formulary Restriction Management

## Overview

A medication management platform designed to implement usage criteria, coordinate authorization processes, and optimize drug selection for hospital pharmacies. This smart contract system manages formulary restrictions, reviews authorization requests, coordinates committee decisions, and ensures appropriate medication use while controlling costs.

## Purpose

The Hospital Pharmacy Formulary Restriction Management system provides:

- **Usage Criteria Implementation**: Define and enforce medication usage guidelines
- **Authorization Request Management**: Process and track prior authorization requests
- **Committee Coordination**: Facilitate pharmacy and therapeutics committee decisions
- **Appropriate Use Monitoring**: Ensure medications are prescribed according to approved criteria
- **Cost Control**: Optimize formulary decisions to balance efficacy and expense

## Features

### Medication Management
- Register restricted medications with specific usage criteria
- Define restriction types (prior authorization, step therapy, quantity limits)
- Track formulary status and restriction levels
- Manage alternative medication recommendations

### Authorization Processing
- Submit authorization requests with clinical justification
- Review and approve/deny requests based on criteria
- Track authorization status and expiration dates
- Document denial reasons and appeal options

### Committee Oversight
- Coordinate P&T committee review and decisions
- Track committee meeting schedules and outcomes
- Implement evidence-based formulary changes
- Monitor restriction effectiveness

### Clinical Decision Support
- Provide alternative medication suggestions
- Track restriction override requests
- Generate utilization reports
- Support quality improvement initiatives

## Smart Contract Architecture

### Core Contract: `formulary-restriction-manager`

**Key Data Structures:**
- Restricted medication registry with usage criteria
- Authorization request tracking and status
- Committee decision records
- Healthcare provider authorization registry

**Main Functions:**
- `add-restricted-medication`: Register medications with restrictions
- `submit-authorization-request`: Request approval for restricted medications
- `review-authorization`: Process authorization requests
- `update-restriction-criteria`: Modify usage guidelines
- `check-authorization-status`: Verify current authorization status
- `generate-utilization-report`: Track restriction compliance

## Use Cases

### For Pharmacists
- Verify authorization before dispensing restricted medications
- Submit clinical justification for special requests
- Track authorization expiration and renewal needs
- Ensure compliance with formulary policies

### For Prescribers
- Understand medication restrictions before prescribing
- Submit authorization requests with supporting documentation
- Receive timely approval or denial notifications
- Access alternative medication recommendations

### For P&T Committee
- Review restriction effectiveness data
- Make evidence-based formulary decisions
- Monitor cost impact of restrictions
- Update criteria based on new clinical evidence

### For Hospital Administration
- Control pharmaceutical costs effectively
- Ensure appropriate medication utilization
- Monitor compliance with formulary policies
- Support quality and safety initiatives

## Technical Stack

- **Language**: Clarity (Stacks blockchain)
- **Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK
- **Deployment**: Stacks blockchain mainnet/testnet

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/lifeofhacks/Hospital-pharmacy-formulary-restriction-management.git

# Navigate to project directory
cd Hospital-pharmacy-formulary-restriction-management

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development environment
clarinet integrate
```

### Deployment

```bash
# Deploy to testnet
clarinet deployments apply -p deployments/testnet.yaml

# Deploy to mainnet
clarinet deployments apply -p deployments/mainnet.yaml
```

## Contract Interface

### Public Functions

#### `add-restricted-medication`
```clarity
(add-restricted-medication (medication-id uint) (name (string-ascii 100)) (restriction-type (string-ascii 50)) (criteria (string-ascii 500)))
```
Add a medication to the restricted formulary list.

#### `submit-authorization-request`
```clarity
(submit-authorization-request (request-id uint) (medication-id uint) (patient-id (string-ascii 50)) (justification (string-ascii 500)))
```
Submit a request for authorization to use a restricted medication.

#### `review-authorization`
```clarity
(review-authorization (request-id uint) (approved bool) (reviewer-notes (string-ascii 500)))
```
Review and approve or deny an authorization request.

### Read-Only Functions

#### `get-medication-details`
```clarity
(get-medication-details (medication-id uint))
```
Retrieve restriction information for a specific medication.

#### `check-authorization-status`
```clarity
(check-authorization-status (request-id uint))
```
Check the current status of an authorization request.

#### `get-active-authorizations`
```clarity
(get-active-authorizations (patient-id (string-ascii 50)))
```
Retrieve all active authorizations for a patient.

## Configuration

### Restriction Types
- **Prior Authorization**: Requires approval before dispensing
- **Step Therapy**: Must try preferred alternatives first
- **Quantity Limits**: Maximum dispensing quantities per time period
- **Prescriber Restrictions**: Limited to specific specialties

### Authorization Duration
- Standard authorization: 90 days
- Extended authorization: 365 days
- Emergency authorization: 72 hours

## Benefits

- **Cost Savings**: Optimize medication spend without compromising care
- **Quality Improvement**: Ensure evidence-based medication use
- **Efficiency**: Streamline authorization processes
- **Transparency**: Clear criteria and decision documentation
- **Compliance**: Maintain regulatory and policy adherence

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or feature requests, please open an issue on GitHub.

## Acknowledgments

Built for hospital pharmacy departments committed to safe, effective, and cost-conscious medication management.
