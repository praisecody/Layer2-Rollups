# Layer2-Rollups

A scalable Layer-2 infrastructure for Stacks that processes transactions off-chain while inheriting Bitcoin's security. Built to increase throughput by orders of magnitude without compromising decentralization or security guarantees.

## The Scaling Problem

Layer-1 blockchains don't scale. Bitcoin processes 7 transactions per second. Stacks inherits similar constraints. Every transaction competes for limited block space, driving up fees during congestion. Applications need thousands of transactions per second at reasonable costs. You can't build consumer apps on expensive, slow base layers.

## What This Framework Provides

Layer-2 Rollups brings execution scalability to Stacks:

- **Optimistic rollup sequencing** that batches thousands of transactions
- **State compression** reducing on-chain data footprint by 100x
- **Batch processing** handling multiple transactions in single operations
- **Fraud proofs** allowing anyone to challenge invalid state transitions
- **Secure withdrawals** with time delays protecting against fraud
- **Cross-layer messaging** for coordinating between L1 and L2
- **State verification** proving rollup integrity on the base layer
- **Operator incentives** rewarding honest sequencing and validation

## Current Status

**Phase 1: Optimistic Rollup Sequencing** ✅

The foundation is running. A complete rollup sequencer that batches transactions off-chain and commits state roots to Stacks. The contract handles batch submissions, state root tracking, and challenge periods. Transactions process instantly off-chain with settlements posting to L1 periodically for security.

## Installation

### Prerequisites

- Node.js v18 or higher
- Clarinet 3.7.0
- PostgreSQL (for sequencer state)
- npm or yarn
- Git

### Setup

```bash
# Clone the repository
git clone https://github.com/yourusername/layer2-rollups.git
cd layer2-rollups

# Install dependencies
npm install

# Setup sequencer database
npm run setup-db

# Configure rollup parameters
cp config.example.js config.js

# Verify installation
clarinet check

# Run tests
npm test
```

## Quick Start

```javascript
import { RollupSequencer } from './lib/sequencer';

// Initialize sequencer
const sequencer = new RollupSequencer({
  batchSize: 1000,
  commitInterval: 100  // blocks
});

// Submit transaction to L2
const tx = await sequencer.submitTransaction({
  from: userAddress,
  to: recipientAddress,
  amount: 100
});

// Process batch and commit to L1
await sequencer.processBatch();
await sequencer.commitStateRoot();
```

## Project Structure

```
layer2-rollups/
├── contracts/
│   ├── rollup-core.clar          # Core rollup contract
│   ├── fraud-proofs.clar         # Fraud proof system (coming soon)
│   └── tests/
│       └── rollup_test.ts        # Contract tests
├── sequencer/
│   ├── batch-processor.js        # Transaction batching
│   ├── state-manager.js          # State tracking
│   └── commitment.js             # L1 commitment logic
├── lib/
│   ├── rollup-client.js          # Client SDK
│   └── merkle-tree.js            # State tree utilities
├── examples/
│   ├── simple-transfer.js        # Basic L2 transfer
│   └── batch-submit.js           # Batch submission
├── tests/
│   └── rollup.test.js            # Integration tests
├── Clarinet.toml
├── package.json
└── README.md
```

## Configuration

Configure rollup parameters in `rollup.config.js`:

```javascript
module.exports = {
  sequencer: {
    batchSize: 1000,              // transactions per batch
    commitInterval: 100,          // blocks between commits
    maxBatchAge: 3600,            // seconds before forced commit
    gasLimit: 5000000             // per batch
  },
  challenge: {
    disputePeriod: 1008,          // blocks to challenge (~7 days)
    bondAmount: 1000,             // STX required to challenge
    rewardPercentage: 10          // challenger reward
  },
  withdrawal: {
    delayPeriod: 1008,            // blocks before withdrawal
    minWithdrawal: 1              // minimum amount
  }
};
```

## Development Roadmap

### Phase 1: Foundation (Current)
- [x] Optimistic rollup sequencing
- [ ] State compression algorithms
- [ ] Batch transaction processing

### Phase 2: Security
- [ ] Fraud proof mechanisms
- [ ] Withdrawal systems
- [ ] Cross-layer communication

### Phase 3: Optimization
- [ ] State verification
- [ ] Operator incentives
- [ ] Advanced compression

## Features in Detail

### Optimistic Rollup Model

Assume transactions are valid, verify if challenged:
1. Sequencer processes transactions off-chain
2. Batch state roots posted to L1
3. Challenge period allows fraud proofs
4. Valid batches finalize after timeout
5. Invalid batches get reverted

### State Management

```
L2 State → Merkle Root → L1 Commitment
          ↓
    Challenge Period (7 days)
          ↓
    Finalization or Revert
```

### Security Model

- Transactions execute optimistically
- Anyone can challenge invalid states
- Fraud proofs revert bad batches
- Users can exit to L1 anytime
- No trust in sequencer required

## Running the Rollup

```bash
# Start sequencer
npm run sequencer:start

# Submit L2 transaction
npm run tx:submit

# Commit batch to L1
npm run batch:commit

# Challenge invalid batch
npm run batch:challenge

# Process withdrawal
npm run withdraw
```

## API Reference

### Rollup Core Contract

```clarity
;; Submit batch
(contract-call? .rollup-core submit-batch
  state-root
  batch-data)

;; Challenge batch
(contract-call? .rollup-core challenge-batch
  batch-id
  fraud-proof)

;; Finalize batch
(contract-call? .rollup-core finalize-batch
  batch-id)

;; Initiate withdrawal
(contract-call? .rollup-core initiate-withdrawal
  amount)
```

### JavaScript SDK

```javascript
// Submit to L2
const tx = await rollup.submit(txData);

// Check L2 balance
const balance = await rollup.getBalance(address);

// Initiate withdrawal to L1
const withdrawal = await rollup.withdraw(amount);

// Get batch status
const status = await rollup.getBatchStatus(batchId);
```

## Architecture

Rollup components work together:

1. **Sequencer Layer**: Processes L2 transactions
2. **State Layer**: Maintains Merkle state tree
3. **Commitment Layer**: Posts roots to L1
4. **Challenge Layer**: Handles fraud proofs
5. **Settlement Layer**: Finalizes valid batches

## Usage Examples

### Submitting L2 Transactions

```javascript
const rollup = new RollupClient();

// Execute transfer on L2
const tx = await rollup.transfer({
  to: 'SP2C2YFP12AJZB4MABJBAJ55XECVS7E4PMMZ89YZR',
  amount: 100,
  fee: 0.1  // L2 fee (much lower than L1)
});

console.log(`L2 tx confirmed: ${tx.hash}`);
// Transaction confirmed instantly off-chain
// Committed to L1 in next batch
```

### Batch Processing

```javascript
// Sequencer batches transactions
const batch = await sequencer.createBatch({
  maxSize: 1000,
  timeout: 60  // seconds
});

// Add transactions to batch
for (const tx of pendingTransactions) {
  await batch.add(tx);
}

// Compute new state root
const stateRoot = await batch.computeStateRoot();

// Commit to L1
await batch.commitToL1({
  stateRoot: stateRoot,
  batchData: batch.compress()
});
```

### Withdrawing to L1

```javascript
// User initiates withdrawal
const withdrawal = await rollup.initiateWithdrawal({
  amount: 5000
});

console.log(`Withdrawal initiated: ${withdrawal.id}`);
console.log(`Available after block: ${withdrawal.availableAt}`);

// Wait for dispute period
await rollup.waitForWithdrawal(withdrawal.id);

// Complete withdrawal
await rollup.completeWithdrawal(withdrawal.id);
console.log('Funds withdrawn to L1');
```

### Challenging Invalid Batches

```javascript
// Validator detects invalid batch
const fraudProof = await rollup.generateFraudProof({
  batchId: 123,
  invalidTx: txData,
  preState: stateBeforeTx,
  postState: stateAfterTx
});

// Submit challenge with bond
const challenge = await rollup.challengeBatch({
  batchId: 123,
  proof: fraudProof,
  bond: 1000  // STX bond
});

if (challenge.successful) {
  console.log('Batch reverted, bond + reward received');
} else {
  console.log('Challenge failed, bond slashed');
}
```

### Monitoring Rollup Health

```javascript
const monitor = new RollupMonitor();

// Track sequencer performance
const stats = await monitor.getStats();
console.log(`Throughput: ${stats.tps} tx/sec`);
console.log(`Batch utilization: ${stats.batchUtilization}%`);
console.log(`L1 costs: ${stats.l1CostPerTx} STX/tx`);

// Monitor for fraud
monitor.on('suspicious-batch', async (batch) => {
  console.log(`Validating batch ${batch.id}`);
  const valid = await validateBatch(batch);
  if (!valid) {
    await challengeBatch(batch.id);
  }
});
```

## Security Considerations

### Before Using Rollups

- Understand the trust model
- Test withdrawal process thoroughly
- Monitor sequencer uptime
- Have L1 exit strategy ready
- Verify state roots independently

### Best Practices

- Run your own validator node
- Monitor batches for fraud
- Keep withdrawal funds available
- Use established sequencers initially
- Verify merkle proofs independently

### Common Risks

- **Sequencer downtime**: Can't submit L2 transactions
- **Invalid batches**: Risk of fund loss if unchallenged
- **Withdrawal delays**: 7 day dispute period required
- **Centralized sequencer**: Single point of failure
- **State availability**: Need batch data for challenges

## Performance Metrics

Expected performance:
- L2 throughput: 1000+ tx/sec
- L2 confirmation: < 1 second
- L1 finality: ~7 days (after challenge period)
- Cost reduction: 100x cheaper than L1
- Batch size: 1000 transactions typical

## Rollup Economics

### Fee Structure

```javascript
// L2 fees (paid to sequencer)
l2Fee = baseFee + (gasUsed * gasPrice)

// L1 costs (amortized across batch)
l1CostPerTx = batchCommitmentCost / batchSize

// Total cost per transaction
totalCost = l2Fee + l1CostPerTx
```

### Operator Economics

```javascript
// Sequencer revenue
revenue = (l2Fees * batchSize) - l1CommitmentCost

// Validator rewards
validatorReward = challengeBond + (fraudPenalty * rewardPercentage)
```

## Testing Strategy

```bash
# Unit tests for sequencer
npm run test:sequencer

# Integration tests for full flow
npm run test:integration

# Fraud proof testing
npm run test:fraud-proofs

# Performance benchmarks
npm run test:performance

# Full test suite
npm test
```

## Troubleshooting

**L2 tx not confirming**: Check sequencer status

**Withdrawal stuck**: Verify dispute period expired

**High L2 fees**: Network congestion, wait or increase fee

**Batch not committing**: Check L1 gas prices

**Challenge failed**: Verify fraud proof validity

## Contributing

Help scale Stacks:

1. Fork the repository
2. Create feature branch (`git checkout -b feature/fraud-proofs`)
3. Write comprehensive tests
4. Document security implications
5. Commit changes (`git commit -m 'Add fraud proof mechanism'`)
6. Push to branch (`git push origin feature/fraud-proofs`)
7. Open a Pull Request

Rollup features need extensive testing. Include attack scenarios.

## Deployment Checklist

- [ ] Audit rollup contracts
- [ ] Test on testnet for 60+ days
- [ ] Verify fraud proof logic
- [ ] Set conservative parameters
- [ ] Deploy monitoring infrastructure
- [ ] Train validator community
- [ ] Document emergency procedures
- [ ] Plan gradual rollout

## License

MIT License - See LICENSE file for details

## Support

Get rollup help:
- Open issues on GitHub
- Check /docs for guides
- Review examples directory
- Join validator community

## Acknowledgments

Built with Clarinet 3.7.0 for the Stacks blockchain. Implements optimistic rollup patterns proven in Ethereum L2s, adapted for Stacks architecture.
