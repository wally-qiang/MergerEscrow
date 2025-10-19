# MergerEscrow

A multi-signature smart contract for managing merger and acquisition transaction funds on the Stacks blockchain. MergerEscrow requires approval from three parties (buyer, seller, and legal counsel) before releasing funds, providing secure and transparent escrow services for M&A transactions.

## Overview

MergerEscrow is a Clarity smart contract that facilitates secure fund management during merger and acquisition transactions. The contract acts as an intermediary holding STX tokens until all three designated parties approve the release of funds. This ensures all stakeholders are aligned before completing the transaction.

## Features

- **Multi-Signature Approval**: Requires approval from buyer, seller, and legal counsel before releasing funds
- **Multiple Concurrent Escrows**: Support for managing multiple escrow transactions simultaneously
- **State Management**: Clear transaction lifecycle with states: created, funded, released, and refunded
- **Approval Revocation**: Parties can revoke their approval before funds are released
- **Refund Capability**: Allows refunding the buyer if all parties agree the deal should be cancelled
- **Participant Tracking**: Efficient lookup system for escrows by participant
- **Transparent Audit Trail**: All approvals and state changes are recorded on-chain
- **Access Control**: Only authorized participants can interact with their respective escrows

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Token Type**: STX (native Stacks tokens)
- **Contract File**: `MergerEscrow_contract/contracts/MergerEscrow.clar`

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this operation |
| u102 | err-escrow-not-found | Escrow ID does not exist |
| u103 | err-escrow-already-exists | Escrow already exists |
| u104 | err-already-approved | Party has already approved |
| u105 | err-insufficient-funds | Insufficient funds for operation |
| u106 | err-escrow-not-funded | Escrow has not been funded yet |
| u107 | err-escrow-already-released | Escrow funds already released |
| u108 | err-escrow-already-refunded | Escrow funds already refunded |
| u109 | err-invalid-amount | Invalid amount specified |
| u110 | err-invalid-participant | Invalid participant address |

### Escrow States

| State | Value | Description |
|-------|-------|-------------|
| state-created | u0 | Escrow created but not yet funded |
| state-funded | u1 | Escrow funded and awaiting approvals |
| state-released | u2 | Funds released to seller |
| state-refunded | u3 | Funds refunded to buyer |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime for development
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for interacting with deployed contracts

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MergerEscrow
```

2. Install dependencies:
```bash
cd MergerEscrow_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating an Escrow

```clarity
(contract-call? .MergerEscrow create-escrow
    'ST1BUYER_ADDRESS
    'ST1SELLER_ADDRESS
    'ST1COUNSEL_ADDRESS
    u1000000  ;; 1 STX in micro-STX
    "Acquisition of Company X"
)
;; Returns: (ok u0)  ;; Escrow ID 0
```

### Funding an Escrow

The buyer must fund the escrow after creation:

```clarity
(contract-call? .MergerEscrow fund-escrow u0)
;; Returns: (ok true)
```

### Approving as Buyer

```clarity
(contract-call? .MergerEscrow approve-as-buyer u0)
;; Returns: (ok true)
```

### Approving as Seller

```clarity
(contract-call? .MergerEscrow approve-as-seller u0)
;; Returns: (ok true)
```

### Approving as Legal Counsel

```clarity
(contract-call? .MergerEscrow approve-as-counsel u0)
;; Returns: (ok true)
;; Note: When the third approval is given, funds automatically release to seller
```

### Revoking Approval

Any party can revoke their approval before all approvals are collected:

```clarity
(contract-call? .MergerEscrow revoke-approval u0)
;; Returns: (ok true)
```

### Refunding an Escrow

If all parties agree to cancel, they can approve and then refund:

```clarity
(contract-call? .MergerEscrow refund-escrow u0)
;; Returns: (ok true)
;; Note: Requires all three parties to have approved first
```

### Querying Escrow Details

```clarity
(contract-call? .MergerEscrow get-escrow u0)
;; Returns: (some { buyer: ..., seller: ..., ... })
```

### Checking Approval Status

```clarity
(contract-call? .MergerEscrow get-approval-status u0)
;; Returns: (ok { buyer-approved: true, seller-approved: false, ... })
```

### Checking if All Approved

```clarity
(contract-call? .MergerEscrow all-approved u0)
;; Returns: true or false
```

### Verifying Participant

```clarity
(contract-call? .MergerEscrow is-participant 'ST1ADDRESS u0)
;; Returns: true or false
```

## Contract Functions Documentation

### Public Functions

#### create-escrow
Creates a new escrow transaction with specified participants and amount.

**Parameters:**
- `buyer` (principal): The buyer's principal address
- `seller` (principal): The seller's principal address
- `legal-counsel` (principal): The legal counsel's principal address
- `amount` (uint): The amount of STX to be held in escrow (in micro-STX)
- `description` (string-ascii 256): A description of the transaction

**Returns:** `(ok uint)` - The escrow ID on success

**Requirements:**
- Amount must be greater than zero
- All three participants must be distinct addresses

#### fund-escrow
Deposits funds into an existing escrow. Must be called by the buyer.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to fund

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be the buyer
- Escrow must be in created state
- Buyer must have sufficient STX balance

#### approve-as-buyer
Records buyer's approval for releasing funds.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to approve

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be the buyer
- Escrow must be funded
- Buyer must not have already approved

#### approve-as-seller
Records seller's approval for releasing funds.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to approve

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be the seller
- Escrow must be funded
- Seller must not have already approved

#### approve-as-counsel
Records legal counsel's approval for releasing funds.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to approve

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be the legal counsel
- Escrow must be funded
- Counsel must not have already approved

**Note:** When the final approval is given, funds automatically transfer to the seller.

#### refund-escrow
Refunds the escrow amount back to the buyer. Requires all parties to have approved.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow to refund

**Returns:** `(ok true)` on success

**Requirements:**
- Escrow must be funded
- All three parties must have approved (indicating mutual consent to cancel)

#### revoke-approval
Allows a party to withdraw their approval before funds are released.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be one of the three participants
- Escrow must still be in funded state (not released or refunded)

### Read-Only Functions

#### get-escrow
Retrieves complete details of an escrow.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow

**Returns:** `(optional escrow-data)` - Escrow details or none if not found

#### is-participant
Checks if an address is a participant in a specific escrow.

**Parameters:**
- `participant` (principal): The principal to check
- `escrow-id` (uint): The escrow ID to check

**Returns:** `bool` - true if participant, false otherwise

#### get-escrow-nonce
Returns the current escrow nonce (the ID that will be assigned to the next escrow).

**Returns:** `uint` - The current nonce value

#### all-approved
Checks if all three parties have approved an escrow.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow

**Returns:** `bool` - true if all approved, false otherwise

#### get-approval-status
Retrieves the approval status for all parties in an escrow.

**Parameters:**
- `escrow-id` (uint): The ID of the escrow

**Returns:**
```clarity
(ok {
    buyer-approved: bool,
    seller-approved: bool,
    counsel-approved: bool,
    all-approved: bool
})
```

## Deployment Guide

### Local Deployment (Clarinet)

1. Initialize Clarinet console:
```bash
clarinet console
```

2. The contract will be automatically deployed in the local environment.

3. Interact with the contract using the Clarinet console or run tests.

### Testnet Deployment

1. Configure your testnet deployment settings in `Clarinet.toml`:
```toml
[network.testnet]
stacks_node_rpc_address = "https://api.testnet.hiro.so"
deployment_fee_rate = 10
```

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Note the deployed contract address for interaction.

### Mainnet Deployment

1. Ensure thorough testing on testnet first.

2. Configure mainnet settings in `Clarinet.toml`:
```toml
[network.mainnet]
stacks_node_rpc_address = "https://api.hiro.so"
deployment_fee_rate = 10
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment and contract functionality.

## Workflow Example

Here's a typical M&A transaction flow using MergerEscrow:

1. **Initiation**: Any party creates the escrow with all participant addresses and the transaction amount
2. **Funding**: The buyer funds the escrow by transferring STX to the contract
3. **Due Diligence**: Parties conduct their due diligence off-chain
4. **Approval Phase**:
   - Buyer approves when satisfied with due diligence
   - Seller approves when ready to complete the sale
   - Legal counsel approves when all legal requirements are met
5. **Automatic Release**: When the third approval is recorded, funds automatically transfer to the seller
6. **Alternative - Cancellation**: If the deal falls through:
   - All parties approve (indicating consent to cancel)
   - Any party calls `refund-escrow` to return funds to the buyer

## Security Notes

### Best Practices

1. **Verify Participants**: Always verify all participant addresses before creating an escrow
2. **Amount Validation**: Ensure the escrow amount matches the agreed-upon transaction value
3. **State Verification**: Check escrow state before performing operations
4. **Approval Coordination**: Coordinate with all parties before approving to avoid premature releases
5. **Private Keys**: Never share private keys or seed phrases

### Security Features

- **Access Control**: Each function validates that only authorized parties can execute it
- **State Guards**: State checks prevent operations on already-completed escrows
- **Atomic Operations**: Fund transfers and state updates occur atomically
- **Immutable Records**: All escrow data is permanently recorded on-chain
- **No Admin Override**: No single party can unilaterally release funds

### Audit Recommendations

Before using in production:
- Conduct a professional security audit
- Perform comprehensive testing with realistic scenarios
- Test edge cases and failure modes
- Verify gas costs for all operations
- Review all error handling paths

### Known Limitations

1. **Irrevocable Funding**: Once funded, funds cannot be withdrawn without approval process
2. **No Dispute Resolution**: The contract does not include built-in dispute resolution mechanisms
3. **Participant Changes**: Participants cannot be changed after escrow creation
4. **Amount Immutability**: The escrow amount cannot be modified after creation
5. **Refund Logic**: Refund reuses the approval flags, so parties must coordinate carefully

## Testing

The project includes comprehensive test suites using Vitest and the Clarinet SDK.

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for continuous testing during development
npm run test:watch
```

### Test Coverage

Tests should cover:
- Escrow creation with various parameters
- Funding operations
- Approval workflows
- State transitions
- Error conditions
- Edge cases
- Access control validation

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Version History

- **1.0.0** - Initial release
  - Multi-signature escrow functionality
  - Three-party approval system
  - Refund capability
  - Approval revocation
  - Comprehensive state management
