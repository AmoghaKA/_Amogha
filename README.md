# SupplyChainFinance: Supply Chain Financing Platform

A blockchain-based supply chain financing platform enabling trade finance, invoice factoring, and lending services for supply chain participants.

## Features

- **Trade Management**: Create and track trade agreements
- **Invoice System**: Generate and manage invoices
- **Financing Requests**: Request financing against invoices
- **Lender Network**: Register lenders and provide capital
- **Automated Payments**: Secure payment processing
- **Loan Repayment**: Track and manage loan repayments

## Smart Contract Functions

### Lender Operations
- `registerLender()` - Register as a lender
- `approveFinancingRequest()` - Approve and fund financing request
- `getLender()` - Get lender details

### Trade Management
- `createTrade()` - Create new trade agreement
- `confirmTrade()` - Confirm trade (buyer)
- `updateTradeStatus()` - Update trade status
- `getUserTrades()` - Get user's trades

### Invoice Operations
- `createInvoice()` - Create invoice for delivered goods
- `payInvoice()` - Pay invoice amount
- `getUserInvoices()` - Get user's invoices

### Financing Functions
- `createFinancingRequest()` - Request invoice financing
- `repayLoan()` - Repay financed amount with interest
- `getUserFinancingRequests()` - Get user's financing requests

### Admin Functions
- `updatePlatformFee()` - Update platform fee
- `withdrawFees()` - Withdraw collected fees

## Installation

```bash
npm install
```

## Usage

### Compile Contracts
```bash
npm run compile
```

### Run Tests
```bash
npm run test
```

### Deploy to Core Testnet
```bash
npm run deploy
```

## Network
- **Network**: Core Testnet
- **RPC URL**: https://rpc.test2.btcs.network
- **Chain ID**: 1114

## Use Cases

- **Trade Finance**: Finance international trade transactions
- **Invoice Factoring**: Get immediate payment for invoices
- **Supply Chain Lending**: Provide working capital to suppliers
- **Payment Terms**: Flexible payment arrangements
- **Credit Management**: Track creditworthiness and reputation

## License

MIT License
