# SkillForge - Freelance Skills Marketplace

Decentralized platform connecting clients with freelance talent through trustless gig escrow.

## Overview

SkillForge enables clients to post paid gigs that freelancers can claim and complete instantly. All funds are held in escrow until work is accepted.

## Key Features

- **Gig Posting**: Create freelance opportunities with defined rewards
- **Instant Claims**: Freelancers accept gigs and receive immediate payment
- **Talent Profiles**: Track completed gigs, reputation, and total earnings
- **Flexible Deadlines**: Extend time windows for open gigs
- **Tip System**: Reward exceptional work with bonus payments
- **Platform Fee**: 1.5% service charge on all transactions

## Core Functions

### For Clients
- `post-gig(description, reward, duration)` - Create new gig opportunity
- `cancel-gig(gig-id)` - Remove unclaimed gig and recover funds
- `extend-deadline(gig-id, extra-time)` - Add more time to deadline
- `tip-talent(freelancer, amount)` - Send bonus payment

### For Freelancers
- `claim-gig(gig-id)` - Accept gig and receive payment
- `fetch-talent(address)` - View freelancer stats

### Read-Only
- `fetch-gig(gig-id)` - Get gig details
- `total-gigs()` - Count all gigs created
- `compute-fee(amount)` - Calculate platform fee

## How It Works

1. **Client** posts gig with reward (funds locked in contract)
2. **Freelancer** claims gig before deadline
3. **Payment** automatically released minus platform fee
4. **Profile** updated with completion stats and reputation boost

## States

- `open` - Accepting claims
- `taken` - Claimed by freelancer
- `closed` - Cancelled by client

## Error Codes

- `u401` - Gig not found
- `u402` - Unauthorized action
- `u403` - Already claimed
- `u404` - Insufficient balance
- `u405` - Invalid input
- `u406` - Deadline expired

## Admin

Platform owner can adjust service charge (max 8%):
```clarity
(adjust-service-charge new-fee)
```

## Use Cases

- Micro-task platforms
- Freelance marketplaces
- Bounty programs
- Quick job boards

---

**Built with Clarity | Deployed on Stacks**