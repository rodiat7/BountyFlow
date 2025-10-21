# BountyFlow - Automated Bug Bounty Distribution System

## Overview

BountyFlow is a decentralized smart contract for managing security bug bounty programs on the Stacks blockchain. It automates reward distribution based on vulnerability severity levels, ensuring security researchers are compensated fairly and transparently for their discoveries.

## Problem Statement

Traditional bug bounty programs face several challenges:
- Manual reward processing is slow and inefficient
- Payment disputes over severity classifications
- Lack of transparency in reward calculations
- Delayed payments affecting researcher trust
- Complex multi-party approval processes

BountyFlow eliminates these issues through automated, on-chain distribution.

## Features

### 🎯 Core Capabilities
- **6 Severity Levels**: Configure rewards for Critical, High, Medium, Low, Info, and other custom tiers
- **Rate-Based Rewards**: Calculate payouts as percentages of the bounty vault
- **Maximum Caps**: Set reward ceilings per severity level
- **Lifetime Tracking**: Monitor total payouts to each hunter
- **Level Management**: Enable/disable severity levels without losing data
- **Instant Payouts**: Automated distribution on claim processing

### 🔒 Security Features
- Program owner-only administration
- Validated severity rate limits
- Immutable payout history
- Gas-efficient sequential processing

## Technical Specifications

- **Blockchain**: Stacks (Clarity Smart Contract)
- **Max Severity Levels**: 6
- **Contract Size**: ~149 lines
- **Error Codes**: 300-304

## Smart Contract Architecture

### Data Structures

```clarity
severity-levels map:
  - level-id (uint)
  - hunter (principal)
  - reward-rate (uint, basis points)
  - max-reward (uint)
  - total-paid (uint)
  - active (bool)
```

### State Variables
- `level-counter`: Total configured severity levels
- `bounty-vault`: Current available rewards pool
- `total-bounties`: Lifetime bounty funds collected
- `claim-sequence`: Number of claim batches processed

## Function Reference

### Administrative Functions

#### `add-severity-level`
Register a new severity level with associated hunter and reward parameters.

**Parameters:**
- `hunter` (principal): Security researcher wallet address
- `reward-rate` (uint): Reward percentage in basis points (100 = 1%)
- `max-reward` (uint): Maximum payout for this level in microSTX

**Returns:** `(ok level-id)` on success

**Example:**
```clarity
;; Critical vulnerability: 50% of vault, max 50 STX
(contract-call? .bountyflow add-severity-level 
  'ST1HUNTER123... 
  u5000 
  u50000000)

;; High vulnerability: 30% of vault, max 30 STX
(contract-call? .bountyflow add-severity-level 
  'ST1HUNTER456... 
  u3000 
  u30000000)
```

**Requirements:**
- Only program owner can call
- Reward-rate must be 1-10000 basis points
- Max-reward must be > 0
- Less than 6 levels already configured

#### `set-level-status`
Enable or disable a severity level temporarily.

**Parameters:**
- `level-id` (uint): ID of the severity level
- `active` (bool): true to enable, false to disable

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Temporarily pause Critical level payouts
(contract-call? .bountyflow set-level-status u1 false)

;; Re-enable
(contract-call? .bountyflow set-level-status u1 true)
```

### Bounty Functions

#### `fund-bounty-vault`
Add funds to the bounty vault for reward distribution.

**Parameters:**
- `amount` (uint): Amount in microSTX (1 STX = 1,000,000 microSTX)

**Returns:** `(ok amount)` on success

**Example:**
```clarity
;; Fund vault with 100 STX for bounty rewards
(contract-call? .bountyflow fund-bounty-vault u100000000)
```

**Requirements:**
- Amount must be > 0
- Caller must have sufficient STX balance
- Funds become available immediately for claims

#### `process-bounty-claims`
Distribute all vault funds to hunters based on their severity levels.

**Parameters:** None

**Returns:** `(ok claim-sequence-id)` on success

**Example:**
```clarity
;; Process all pending bounty claims
(contract-call? .bountyflow process-bounty-claims)
```

**Requirements:**
- Vault must have balance > 0
- Distributes to all active severity levels
- Resets vault to 0 after distribution

### Query Functions

#### `program-stats`
Retrieve bug bounty program statistics.

**Returns:**
```clarity
{
  severity-levels: uint,
  total-bounties: uint,
  bounty-vault: uint,
  claim-sequence: uint
}
```

**Example:**
```clarity
(contract-call? .bountyflow program-stats)
;; Returns: {severity-levels: u4, total-bounties: u200000000, bounty-vault: u50000000, claim-sequence: u15}
```

#### `fetch-level`
Get detailed information about a specific severity level.

**Parameters:**
- `level-id` (uint): Severity level ID

**Returns:** Severity level details or none

**Example:**
```clarity
(contract-call? .bountyflow fetch-level u1)
```

#### `all-severity-levels`
Retrieve all configured severity levels.

**Returns:** List of severity level records

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 300 | ERR-FORBIDDEN | Caller is not program owner |
| 301 | ERR-BAD-VALUE | Invalid parameter value |
| 302 | ERR-CAPACITY-FULL | Maximum severity levels reached |
| 303 | ERR-EMPTY-VAULT | Bounty vault has no funds |
| 304 | ERR-INVALID-SEVERITY | Reward rate out of valid range |

## Usage Examples

### Example 1: Complete Bug Bounty Program Setup

```clarity
;; Setup 5 severity levels with descending rewards
;; Critical: 40% share, max 40 STX
(contract-call? .bountyflow add-severity-level 'ST1CRITICAL... u4000 u40000000)

;; High: 30% share, max 25 STX
(contract-call? .bountyflow add-severity-level 'ST1HIGH... u3000 u25000000)

;; Medium: 20% share, max 15 STX
(contract-call? .bountyflow add-severity-level 'ST1MEDIUM... u2000 u15000000)

;; Low: 8% share, max 5 STX
(contract-call? .bountyflow add-severity-level 'ST1LOW... u800 u5000000)

;; Info: 2% share, max 1 STX
(contract-call? .bountyflow add-severity-level 'ST1INFO... u200 u1000000)

;; Fund quarterly bounty budget
(contract-call? .bountyflow fund-bounty-vault u200000000) ;; 200 STX

;; Process claims at end of quarter
(contract-call? .bountyflow process-bounty-claims)
```

### Example 2: Monthly Bounty Cycle

```clarity
;; Month 1: Fund and process
(contract-call? .bountyflow fund-bounty-vault u50000000)
(contract-call? .bountyflow process-bounty-claims)

;; Month 2: Fund and process
(contract-call? .bountyflow fund-bounty-vault u75000000)
(contract-call? .bountyflow process-bounty-claims)

;; Check program stats
(contract-call? .bountyflow program-stats)
```

### Example 3: Managing Severity Levels

```clarity
;; Temporarily disable Info level (too many low-quality reports)
(contract-call? .bountyflow set-level-status u5 false)

;; After improving guidelines, re-enable
(contract-call? .bountyflow set-level-status u5 true)

;; View specific level performance
(contract-call? .bountyflow fetch-level u1)
```

## Distribution Logic

### Reward Calculation Process

1. **Vault Total**: Current bounty vault balance
2. **Rate Calculation**: `(vault × reward-rate) / 10000`
3. **Cap Enforcement**: `min(calculated-reward, max-reward)`
4. **Transfer**: Send computed amount to hunter
5. **Tracking**: Update lifetime total-paid amount

### Example Calculation

**Setup:**
- Bounty Vault: 100 STX (100,000,000 microSTX)
- Critical Level: 4000 bps (40%), cap 50 STX
- High Level: 3000 bps (30%), cap 25 STX
- Medium Level: 2000 bps (20%), cap 15 STX

**Calculation:**
- Critical: (100M × 4000) / 10000 = 40M (40 STX) ✓ Under cap
- High: (100M × 3000) / 10000 = 30M (30 STX)
  - Exceeds cap → Capped at 25 STX
- Medium: (100M × 2000) / 10000 = 20M (20 STX)
  - Exceeds cap → Capped at 15 STX
- Total Distributed: 40 + 25 + 15 = 80 STX

## Deployment Guide

### Prerequisites
- Stacks wallet with STX
- Clarinet CLI or Hiro Platform
- Understanding of bug bounty programs

### Deployment Steps

1. **Setup Project**
```bash
clarinet new bug-bounty-program
cd bug-bounty-program
```

2. **Add Contract**
```bash
# Copy bountyflow.clar to contracts/
clarinet check
```

3. **Configure Severity Levels**
Create deployment plan with your severity structure

4. **Test Thoroughly**
```bash
clarinet test
```

5. **Deploy**
```bash
clarinet deploy --testnet  # Test first
clarinet deploy --mainnet  # Production
```

## Best Practices

### Severity Configuration
- ✅ Align severity definitions with CVSS scoring
- ✅ Set clear escalation criteria
- ✅ Document severity examples for researchers
- ✅ Review and adjust rates based on program maturity

### Reward Structure
- ✅ Critical vulnerabilities: 40-50% of vault
- ✅ High vulnerabilities: 25-35% of vault
- ✅ Medium vulnerabilities: 15-25% of vault
- ✅ Low/Info: 5-10% of vault
- ✅ Leave 10-20% buffer for exceptional finds

### Vault Management
- ✅ Fund vault based on expected submissions
- ✅ Process claims monthly or quarterly
- ✅ Maintain 3-6 months runway
- ✅ Announce funding schedules publicly

### Program Operations
- ✅ Publish clear vulnerability disclosure policy
- ✅ Set response time expectations
- ✅ Maintain communication with hunters
- ✅ Provide validation criteria upfront

## Severity Level Examples

### Critical (40-50% share)
- Remote code execution
- SQL injection with data access
- Authentication bypass
- Critical privilege escalation

### High (25-35% share)
- Stored XSS in critical pages
- IDOR with sensitive data
- CSRF on critical actions
- Server-side request forgery

### Medium (15-25% share)
- Reflected XSS
- Open redirect to phishing
- Information disclosure
- Rate limiting bypass

### Low (5-10% share)
- Clickjacking
- Missing security headers
- Verbose error messages
- Cookie security issues

### Informational (1-5% share)
- Best practice violations
- Low-impact misconfigurations
- Documentation issues
- Non-exploitable findings

## Integration Examples

### Web3 Dashboard (React)

```javascript
import { useConnect } from '@stacks/connect-react';
import { uintCV, principalCV } from '@stacks/transactions';

function BountyDashboard() {
  const { doContractCall } = useConnect();
  
  const processClaims = async () => {
    await doContractCall({
      contractAddress: 'ST1...',
      contractName: 'bountyflow',
      functionName: 'process-bounty-claims',
      functionArgs: [],
      onFinish: (data) => {
        console.log('Claims processed:', data);
      }
    });
  };
  
  return <button onClick={processClaims}>Process Claims</button>;
}
```

### Automated Funding Script

```javascript
const { makeContractCall, broadcastTransaction } = require('@stacks/transactions');

// Auto-fund vault monthly
async function monthlyFunding() {
  const monthlyBudget = 100000000; // 100 STX
  
  const txOptions = {
    contractAddress: 'ST1...',
    contractName: 'bountyflow',
    functionName: 'fund-bounty-vault',
    functionArgs: [uintCV(monthlyBudget)],
    // ... network and signer options
  };
  
  const transaction = await makeContractCall(txOptions);
  return await broadcastTransaction(transaction);
}

// Run via cron job
monthlyFunding();
```

## FAQ

**Q: Can I modify reward rates after setting them?**
A: No, you must disable the level and create a new one with updated rates.

**Q: What happens if vault can't cover all rewards?**
A: Each level receives their percentage share of available funds, respecting individual caps.

**Q: Can one hunter have multiple severity levels?**
A: Yes! Each severity level is independent and can be assigned to the same hunter.

**Q: How do I handle multiple vulnerabilities of the same severity?**
A: Fund vault with total amount needed, then process claims once per batch.

**Q: Can researchers claim directly?**
A: No, only the program owner can process claims to maintain control.

**Q: What if a level is inactive during claim processing?**
A: Inactive levels are skipped and receive no payout for that cycle.

## Security Considerations

### Before Deployment
- Audit severity definitions
- Test with small amounts
- Verify hunter addresses
- Set conservative caps initially

### During Operations
- Monitor vault balance regularly
- Review payout fairness
- Track researcher satisfaction
- Adjust based on submission quality

### Emergency Procedures
- Can disable levels immediately
- Cannot withdraw vault funds (by design)
- All payouts are final and auditable

## Comparison with Traditional Programs

| Feature | BountyFlow | Traditional |
|---------|------------|-------------|
| Payment Speed | Instant | 30-90 days |
| Transparency | 100% on-chain | Opaque |
| Dispute Resolution | Clear rules | Subjective |
| Processing Cost | Minimal gas | High admin overhead |
| Scalability | Unlimited | Limited by staff |

## Support & Community

- **Stacks Discord**: Get help from community
- **Documentation**: [Clarity Docs](https://docs.stacks.co/clarity)
- **Bug Bounty Best Practices**: [HackerOne Resources](https://www.hackerone.com)

## Roadmap

- [ ] Multi-signature approval workflow
- [ ] Time-locked reward vesting
- [ ] NFT badges for top hunters
- [ ] Integration with vulnerability databases

