A blockchain-based reward system that incentivizes sustainable transportation choices by issuing credits for biking, walking, and electric vehicle usage.

## Overview

This smart contract platform allows users to earn tokenized rewards for choosing emission-free transportation methods. The system tracks transport activities, validates sessions, and distributes credits based on distance traveled and transport mode selected.

## Core Features

### Transport Mode Registration
Users can log their eco-friendly travel activities across three categories:
- **Walking**: Base credit rate for pedestrian travel
- **Biking**: Enhanced credit rate for bicycle commutes
- **Electric Vehicle**: Premium credit rate for electric car, scooter, or bus usage

### Credit Calculation
The system calculates rewards based on:
- Distance traveled (measured in kilometers)
- Transport mode multiplier
- Verification status of the journey
- User's historical activity streak

### Activity Tracking
Complete session management including:
- Journey start and end timestamps
- GPS-based distance verification
- Transport mode validation
- Session completion status
- Historical activity records

### Rewards Distribution
Automated credit allocation with:
- Real-time balance updates
- Cumulative lifetime earnings tracking
- Streak bonus multipliers
- Monthly leaderboard rankings

### User Profiles
Comprehensive user data including:
- Total credits earned
- Number of verified trips
- Current activity streak
- Carbon offset estimates
- Transport mode preferences

## Technical Architecture

### Data Storage
- **User Registry**: Maps principal addresses to profile data
- **Activity Logs**: Chronological record of all transport sessions
- **Credit Balances**: Current and historical token holdings
- **Verification Queue**: Pending sessions awaiting validation

### Security Features
- Principal-based authentication
- Session ownership verification
- Double-spending prevention
- Admin-controlled parameters
- Emergency pause functionality

## Contract Functions

### Public Functions
- `start-journey`: Begin a new transport session
- `complete-journey`: Finalize session and claim credits
- `check-balance`: View current credit holdings
- `get-user-stats`: Retrieve comprehensive user metrics
- `transfer-credits`: Send credits to another user
- `redeem-credits`: Exchange credits for benefits

### Read-Only Functions
- `get-credit-rate`: View current multipliers per transport mode
- `calculate-potential-credits`: Estimate earnings before completion
- `get-journey-history`: Retrieve past activity records
- `get-leaderboard`: View top earners
- `verify-session`: Check session validity

### Admin Functions
- `update-credit-rates`: Adjust earning multipliers
- `verify-journey`: Manually approve sessions
- `pause-contract`: Emergency stop mechanism
- `update-parameters`: Modify system settings

## Usage Example

### Starting a Journey
```clarity
(contract-call? .green-transport-credits start-journey u2 u1500)
;; mode: 2 (biking), estimated-distance: 1500 meters
```

### Completing a Journey
```clarity
(contract-call? .green-transport-credits complete-journey u12345)
;; session-id: 12345
```

### Checking Balance
```clarity
(contract-call? .green-transport-credits check-balance tx-sender)
```

## Credit Economics

### Base Rates (per kilometer)
- Walking: 10 credits
- Biking: 15 credits  
- Electric Vehicle: 20 credits

### Bonus Multipliers
- 7-day streak: 1.1x
- 30-day streak: 1.25x
- 90-day streak: 1.5x
- Verified routes: 1.2x

## Environmental Impact

Each credit represents approximately:
- 50 grams of CO2 prevented from entering the atmosphere
- Equivalent to traditional vehicle travel distance offset
- Contribution to cleaner urban air quality

## Development Setup

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity language
- Text editor or IDE with Clarity support

### Installation
```bash
clarinet integrate
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Configuration

System parameters are defined in `Clarinet.toml` and can be adjusted for different network environments (Devnet, Testnet, Mainnet).

## Contributing

This project follows clean code principles with a focus on logical correctness and simplicity. All functions are self-contained within a single contract file.

## License

MIT License - Free to use and modify for sustainable transportation initiatives.
