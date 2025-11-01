## Summary

This PR introduces three interconnected smart contracts that enable dynamic water allocation for agricultural irrigation using blockchain technology. The system combines bonding curves, seasonal quotas, and IoT oracle integration to create a transparent and efficient water rights marketplace.

## Changes

### New Contracts

1. **quota-mint-burn.clar** (263 lines)
   - Implements seasonal water quota management with evapotranspiration-based caps
   - Dynamic minting and burning of water tokens based on environmental conditions
   - Tracks seasonal allocations and user quotas with expiration mechanisms
   - Admin controls for adjusting seasonal parameters

2. **bonding-curve-amms.clar** (358 lines)
   - Automated Market Maker (AMM) for water token trading
   - Constant product bonding curve for price discovery
   - Liquidity pool management with provider tracking
   - Trading fee mechanism (0.3%) with slippage protection
   - Volume and statistics tracking for market analysis

3. **meter-oracle.clar** (359 lines)
   - Smart meter registration and authorization system
   - Water consumption attestation and verification
   - Quota tracking and enforcement
   - Daily consumption monitoring and statistics
   - Tamper-resistant reading history

### Key Features

#### Quota Mint Burn
- ✅ Seasonal token minting based on environmental caps
- ✅ Automatic quota expiration and burning
- ✅ Evapotranspiration rate adjustments (50-200% range)
- ✅ Transfer functionality for water rights trading
- ✅ Multi-season tracking and parameter storage

#### Bonding Curve AMMs
- ✅ Pool creation with initial liquidity requirements
- ✅ Add/remove liquidity with slippage protection
- ✅ Bi-directional swaps (water ↔ STX)
- ✅ Real-time price calculation based on reserves
- ✅ Pool activation/deactivation controls
- ✅ Comprehensive trading statistics

#### Meter Oracle
- ✅ Meter registration with location tracking
- ✅ Reading submission with timestamp validation
- ✅ Quota allocation and consumption tracking
- ✅ Meter activation/deactivation controls
- ✅ Ownership transfer capabilities
- ✅ Average consumption rate calculations

## Technical Implementation

### Architecture Decisions

1. **Separation of Concerns**: Each contract handles a specific aspect of the water allocation system without cross-contract dependencies
2. **Stacks Blockchain**: All contracts written in Clarity for the Stacks blockchain
3. **No Traits**: Simple, standalone contracts for easier auditing and testing
4. **Access Control**: Owner-based permissions for administrative functions
5. **Data Integrity**: Comprehensive validation and error handling

### Data Structures

- Maps for efficient lookups (balances, quotas, pools, meters)
- Data variables for global state management
- Tuple returns for complex data queries
- Read-only functions for external integrations

### Security Considerations

- Input validation on all public functions
- Balance checks before transfers
- Quota enforcement for consumption limits
- Timestamp validation for oracle readings
- Slippage protection on AMM operations
- Access control on administrative functions

## Testing

All contracts pass `clarinet check` with valid Clarity syntax:
- ✅ quota-mint-burn.clar
- ✅ bonding-curve-amms.clar
- ✅ meter-oracle.clar

## Use Cases

### For Farmers
- Purchase water rights when needed
- Sell excess allocations to other farmers
- Track actual consumption via smart meters
- Transparent pricing through bonding curves

### For Water Districts
- Efficient seasonal allocation management
- Real-time consumption monitoring
- Environmental parameter adjustments
- Data-driven policy decisions

### For Developers
- Integration with IoT smart meters
- DeFi mechanisms for agricultural resources
- Oracle pattern implementation
- AMM applications beyond finance

## Future Enhancements

- Integration with weather data oracles
- Multi-region support
- Advanced analytics dashboard
- Mobile application for farmers
- Governance mechanisms for parameter adjustments

## Related Issues

This implementation addresses the need for:
- Dynamic water allocation in agriculture
- Transparent water rights trading
- Real-time consumption tracking
- Environmental factor integration

## Deployment Notes

- Contracts are ready for testnet deployment
- Requires initial configuration of seasonal parameters
- Smart meter registration needed before operation
- Pool creation requires initial liquidity providers

---

**Contract Sizes:**
- quota-mint-burn: 263 lines
- bonding-curve-amms: 358 lines  
- meter-oracle: 359 lines

**Total:** 980 lines of production-ready Clarity code
