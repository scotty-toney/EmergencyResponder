# EmergencyResponder

A sophisticated address reputation system smart contract designed for tracking and scoring protocol emergency response team effectiveness on the Stacks blockchain.

## Description

EmergencyResponder is a comprehensive smart contract that manages a reputation-based system for emergency responders within blockchain protocols. The system tracks responder performance, assigns tier-based rankings, and maintains detailed audit trails of emergency incidents and responses. This enables protocols to identify their most effective emergency responders and ensure rapid, quality responses to critical incidents.

## Features

### Core Functionality
- **Responder Registration**: Allow users to register as emergency responders with initial reputation scores
- **Emergency Reporting**: Enable reporting of protocol emergencies with severity levels (1-5 scale)
- **Response Tracking**: Monitor response times and effectiveness of emergency interventions
- **Reputation Scoring**: Dynamic reputation calculation based on performance metrics
- **Tier System**: Four-tier ranking system (Bronze, Silver, Gold, Platinum) based on reputation
- **Admin Controls**: Administrative functions for managing responders and resolving emergencies

### Reputation Management
- **Performance-Based Scoring**: Reputation adjustments based on successful responses, response time, and accuracy
- **Penalty System**: Deductions for false alarms and late responses
- **Reward System**: Bonuses for successful emergency resolutions and quick response times
- **Audit Trail**: Complete history of all responses and outcomes for transparency

### Security Features
- **Access Control**: Admin-only functions for critical operations
- **Data Validation**: Input validation for all user-provided data
- **State Management**: Comprehensive tracking of emergency and responder states

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Constants and Limits
- **Reputation Range**: 0 - 1000 points
- **Severity Levels**: 1 (Low) to 5 (Critical)
- **Starting Reputation**: 100 points
- **Emergency Response Reward**: 50 points base + (severity × 10)
- **Late Response Penalty**: 10 points
- **False Alarm Penalty**: 25 points

### Tier Requirements
- **Bronze**: 0 - 249 points
- **Silver**: 250 - 499 points
- **Gold**: 500 - 749 points
- **Platinum**: 750+ points

## Installation

### Prerequisites
- Node.js (v14 or higher)
- Clarinet CLI tool
- Stacks wallet for deployment

### Setup
1. Clone the repository:
```bash
git clone <repository-url>
cd EmergencyResponder
```

2. Navigate to the contract directory:
```bash
cd EmergencyResponder_contract
```

3. Install dependencies:
```bash
npm install
```

4. Initialize Clarinet (if not already done):
```bash
clarinet integrate
```

### Local Development
Run local tests and development environment:
```bash
clarinet console
```

Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Registering as a Responder
```clarity
;; Register as an emergency responder
(contract-call? .EmergencyResponder register-responder)
```

### Reporting an Emergency
```clarity
;; Report a critical security incident
(contract-call? .EmergencyResponder report-emergency
  "Critical smart contract vulnerability detected"
  u5)
```

### Responding to an Emergency
```clarity
;; Respond to emergency with ID 1
(contract-call? .EmergencyResponder respond-to-emergency u1)
```

### Checking Responder Information
```clarity
;; Get responder details
(contract-call? .EmergencyResponder get-responder 'SP1ABC...)
```

### Admin Operations
```clarity
;; Resolve an emergency (admin only)
(contract-call? .EmergencyResponder resolve-emergency
  u1      ;; emergency-id
  true    ;; successful resolution
  false)  ;; not a false alarm
```

## Contract Functions Documentation

### Public Functions

#### `register-responder()`
Registers the transaction sender as an emergency responder.
- **Returns**: `(ok true)` on success, error code on failure
- **Initial State**: 100 reputation points, Bronze tier, active status

#### `report-emergency(description, severity)`
Creates a new emergency incident report.
- **Parameters**:
  - `description`: String (max 256 characters) describing the emergency
  - `severity`: Uint (1-5) indicating emergency severity level
- **Returns**: Emergency ID on success, error code on failure

#### `respond-to-emergency(emergency-id)`
Allows registered responders to respond to active emergencies.
- **Parameters**:
  - `emergency-id`: Uint identifying the emergency
- **Returns**: `(ok true)` on successful response registration

#### `resolve-emergency(emergency-id, successful, false-alarm)`
Admin function to resolve emergencies and update responder reputation.
- **Parameters**:
  - `emergency-id`: Uint identifying the emergency
  - `successful`: Boolean indicating if response was successful
  - `false-alarm`: Boolean indicating if emergency was a false alarm
- **Access**: Admin only

#### `set-responder-status(responder, active)`
Admin function to activate/deactivate responders.
- **Parameters**:
  - `responder`: Principal address of the responder
  - `active`: Boolean status to set
- **Access**: Admin only

#### `transfer-admin(new-admin)`
Transfers contract administration to a new principal.
- **Parameters**:
  - `new-admin`: Principal address of new administrator
- **Access**: Current admin only

### Read-Only Functions

#### `get-responder(responder)`
Retrieves complete responder information including reputation, statistics, and tier.

#### `get-emergency(emergency-id)`
Fetches emergency incident details and resolution status.

#### `get-response-history(emergency-id, responder)`
Returns response history for specific emergency-responder combinations.

#### `get-tier-name(reputation)`
Converts reputation score to tier name string.

#### `meets-tier-requirement(responder, required-tier)`
Checks if responder meets minimum reputation for specified tier.

#### `get-admin()`
Returns current contract administrator principal.

#### `get-next-emergency-id()`
Returns the next emergency ID to be assigned.

## Deployment Guide

### Testnet Deployment
1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment
1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure sufficient STX for deployment fees
3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Setup
1. Verify contract deployment
2. Configure initial admin settings
3. Register initial emergency responders
4. Test emergency reporting and response workflows

## Security Notes

### Access Control
- **Admin Functions**: Critical functions require admin authorization
- **Responder Validation**: Only registered, active responders can respond to emergencies
- **Input Validation**: All user inputs are validated for type and range constraints

### Best Practices
- **Regular Audits**: Monitor response patterns for potential gaming or abuse
- **Reputation Monitoring**: Watch for unusual reputation changes that might indicate system manipulation
- **Emergency Verification**: Implement additional verification layers for critical emergencies
- **Admin Key Security**: Secure admin private keys using multi-signature or hardware wallets

### Known Limitations
- **Single Admin Model**: Current implementation uses single admin; consider multi-sig for production
- **Response Time Accuracy**: Depends on block-based timing which may vary
- **Reputation Gaming**: Monitor for potential strategies to artificially inflate scores

### Recommended Security Measures
1. Implement emergency response validation through multiple channels
2. Regular security audits of contract logic and admin operations
3. Monitor for unusual patterns in emergency reporting or response behavior
4. Consider implementing time-locked admin functions for critical operations
5. Establish clear governance procedures for reputation disputes

## Error Codes

- `u100`: Not authorized
- `u101`: Responder not found
- `u102`: Responder already exists
- `u103`: Invalid score/severity
- `u104`: Emergency not found
- `u105`: Emergency already resolved
- `u106`: Insufficient reputation
- `u107`: Invalid tier

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and add tests
4. Submit a pull request

## License

This project is available under standard open-source licensing terms. Please review the LICENSE file for specific details.