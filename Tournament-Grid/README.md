# Decentralized Competitive Gaming Tournament Platform

A blockchain-based tournament management system built on Stacks that enables skill-based matchmaking, automated bracket organization, transparent rating systems, and secure prize pool distribution.

## Features

- **Skill-Based Matchmaking**: Players are automatically matched with opponents of similar skill levels
- **Transparent Rating System**: ELO-style rating system with automatic updates based on match results
- **Secure Prize Pool Management**: Registration fees are securely held and managed by the smart contract
- **Automated Tournament Brackets**: Players are organized into skill-based brackets (tiers)
- **Comprehensive Player Profiles**: Track wins, losses, skill ratings, and tournament status
- **Administrative Controls**: Platform management functions for system maintenance

## Smart Contract Overview

### Core Components

1. **Player Registration System**: Create and manage player gaming profiles
2. **Tournament Queue Management**: Join/leave matchmaking queues based on skill level
3. **Match Creation & Results**: Initialize matches and record outcomes
4. **Skill Rating System**: Dynamic rating adjustments based on performance
5. **Administrative Functions**: Platform management and maintenance tools

## Getting Started

### Prerequisites

- Stacks wallet with STX tokens for registration fees
- Access to a Stacks blockchain network (mainnet or testnet)

### Player Registration

1. **Create Gaming Profile**
   ```clarity
   (contract-call? .tournament-platform create-player-gaming-profile)
   ```
   - Creates a new player profile with default rating of 1000 points
   - Initial stats: 0 wins, 0 losses

2. **Join Tournament Queue**
   ```clarity
   (contract-call? .tournament-platform enter-tournament-matchmaking-queue)
   ```
   - Requires payment of registration fee (default: 1000 microSTX)
   - Automatically places you in appropriate skill bracket

## How It Works

### Skill Bracket System

Players are organized into skill brackets based on their rating:
- **Bracket Calculation**: `skill-rating ÷ 100`
- **Example**: Rating 1250 → Bracket 12
- **Maximum Players per Bracket**: 49 players

### Rating System

- **Starting Rating**: 1000 points
- **Win Bonus**: +25 points
- **Loss Penalty**: -25 points (minimum rating: 1 point)
- **Automatic Updates**: Ratings update after each completed match

### Match Process

1. **Find Opponent**: Use automated matchmaking or manual opponent discovery
2. **Initialize Match**: Create a match between two registered players
3. **Compete**: Play your game/competition outside the blockchain
4. **Report Results**: Submit match winner to update ratings and records

## Public Functions

### Player Functions

- `create-player-gaming-profile()` - Register as a new player
- `enter-tournament-matchmaking-queue()` - Join matchmaking with registration fee
- `exit-tournament-matchmaking-queue()` - Leave the tournament queue
- `discover-tournament-opponent()` - Find and create match with random opponent
- `initialize-tournament-match(competitor1, competitor2)` - Create new match
- `finalize-tournament-match-results(match-id, winner)` - Report match results

### Query Functions

- `fetch-player-profile-information(player-address)` - Get player stats
- `fetch-tournament-match-details(match-id)` - Get match information
- `fetch-skill-bracket-participants(bracket-tier)` - List players in bracket
- `calculate-bracket-tier-for-rating(rating)` - Determine bracket for rating
- `fetch-current-registration-fee()` - Get current entry fee
- `check-platform-operational-status()` - Check if platform is active

## Administrative Functions

*Admin-only functions for platform management:*

- `modify-tournament-registration-fee(amount)` - Update entry fee
- `transfer-administrative-control(new-admin)` - Change platform admin
- `toggle-platform-operational-status(enabled)` - Enable/disable platform
- `reset-tournament-bracket-participants(bracket)` - Clear bracket
- `modify-player-skill-rating(player, new-rating)` - Manually adjust rating
- `withdraw-accumulated-platform-revenue(amount)` - Withdraw platform fees

## Data Structures

### Player Profile
```clarity
{
  skill-rating-points: uint,
  total-wins: uint,
  total-losses: uint,
  last-activity-block: uint,
  current-tournament-status: string
}
```

### Tournament Match
```clarity
{
  first-competitor: principal,
  second-competitor: principal,
  match-winner: optional principal,
  match-creation-block: uint
}
```

## Configuration Variables

- **Registration Fee**: Default 1000 microSTX (adjustable by admin)
- **Platform Admin**: Contract deployer (transferable)
- **Platform Status**: Enabled/disabled toggle
- **Max Bracket Size**: 49 players per skill bracket

## Error Codes

| Code | Description |
|------|-------------|
| 1001 | Unauthorized access |
| 1002 | Player profile not found |
| 1003 | Player profile already exists |
| 1004 | Already registered in tournament |
| 1005 | Not registered in tournament queue |
| 1006 | Tournament bracket at capacity |
| 1007 | Invalid skill rating value |
| 1008 | Insufficient balance for entry |
| 1009 | Platform under maintenance |
| 1010 | Tournament match not found |
| 1011 | Invalid match identifier |
| 1012 | Invalid registration fee amount |
| 1013 | Skill bracket out of bounds |

## Security Features

- **Access Control**: Admin-only functions protected
- **Balance Verification**: Checks STX balance before registration
- **Input Validation**: All parameters validated before processing
- **Overflow Protection**: Safe arithmetic operations
- **Status Verification**: Platform operational status checks

## Example Usage Flow

1. **Deploy Contract** - Admin deploys the smart contract
2. **Create Profile** - Player calls `create-player-gaming-profile()`
3. **Join Queue** - Player calls `enter-tournament-matchmaking-queue()` with fee
4. **Find Match** - Player calls `discover-tournament-opponent()` or admin creates match
5. **Play Game** - Players compete in their chosen game/sport
6. **Report Winner** - Winner or admin calls `finalize-tournament-match-results()`
7. **Ratings Update** - System automatically updates both players' ratings

## Platform Economics

- **Entry Fees**: Collected from all tournament participants
- **Revenue Model**: Platform retains registration fees as revenue
- **Prize Distribution**: Can be implemented in future versions
- **Fee Adjustment**: Admin can modify registration costs based on demand

## Development & Deployment

This smart contract is written in Clarity for the Stacks blockchain. To deploy:

1. Set up Stacks development environment
2. Deploy contract to testnet for testing
3. Verify all functions work correctly
4. Deploy to mainnet for production use