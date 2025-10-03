# FreelanceConnect: Blockchain-Based Freelance Marketplace

A decentralized platform enabling trustless agreements between service providers and clients through blockchain-enforced smart contracts.

## Overview

FreelanceConnect removes traditional intermediaries from freelance transactions by implementing automated escrow, reputation tracking, milestone-based payments, and dispute arbitration directly on the blockchain. The platform ensures secure payments and quality service delivery through transparent community governance.

## Features

- **Automated Escrow**: Secure fund holding until work completion
- **Reputation System**: Track provider performance and client reliability
- **Milestone-Based Payments**: Support for phased project delivery
- **Dispute Resolution**: Transparent arbitration process with evidence submission
- **Provider Verification**: Admin-controlled certification system
- **Rating System**: Five-star rating mechanism for quality assurance
- **Platform Governance**: Configurable commission rates and maintenance modes

## Contract Architecture

### Data Structures

#### Work Agreements
Stores complete contract details including parties, timeline, payment amount, state, and work description.

#### Provider Profiles
Tracks service provider metrics including average rating, completed projects, success rate, earnings, expertise field, and verification status.

#### Requester Profiles
Maintains client information including company name, project count, budget patterns, spending history, and trust score.

#### Disputes
Records dispute details with reporter information, complaint description, resolution state, arbitrator decisions, and evidence hashes.

#### Milestones
Enables phased delivery with individual milestone tracking, payment allocation, and acceptance status.

## Core Functions

### Administrative Functions

**reassign-admin-role**
- Transfers platform administration to a new wallet
- Restricted to current admin only

**set-platform-availability**
- Enables or disables platform for maintenance
- Controls whether new agreements can be created

**modify-commission-rate**
- Adjusts platform commission percentage
- Maximum rate capped at 10% (1000 basis points)

**certify-provider**
- Verifies provider credentials and expertise
- Admin-controlled verification process

### Agreement Lifecycle

**establish-work-agreement**
- Creates new work agreement between parties
- Parameters: agreement ID, provider, requester, timestamps, payment amount, description
- Validates all inputs and ensures platform availability
- Initializes participant profiles if needed

**confirm-agreement-terms**
- Service provider accepts agreement terms
- Transitions status from "pending-acceptance" to "in-progress"

**deliver-completed-work**
- Provider submits deliverables for review
- Transitions status to "under-review"

**finalize-and-pay**
- Client approves work and releases payment
- Updates provider success metrics
- Marks agreement as completed

### Dispute Management

**raise-agreement-dispute**
- Either party can initiate dispute resolution
- Requires complaint details and optional evidence hash
- Transitions agreement to "disputed" status
- Sets resolution deadline (1008 blocks)

**arbitrate-dispute**
- Admin resolves disputes with final decision
- Updates dispute record with resolution outcome
- Applies final agreement status

### Rating System

**submit-provider-rating**
- Allows rating of service providers (1-5 scale)
- Updates provider's average rating
- Can specify expertise field

## Read-Only Functions

- **fetch-agreement-data**: Retrieve complete agreement information
- **fetch-provider-profile**: Get provider statistics and reputation
- **fetch-requester-profile**: Access client profile data
- **fetch-dispute-data**: View dispute details and resolution
- **fetch-admin-wallet**: Get current administrator address
- **fetch-platform-metrics**: View platform-wide statistics
- **fetch-milestone-data**: Retrieve specific milestone information

## Agreement States

- **pending-acceptance**: Agreement created, awaiting provider confirmation
- **in-progress**: Active work period
- **under-review**: Deliverables submitted, awaiting client approval
- **completed**: Successfully finished and paid
- **disputed**: Under dispute resolution
- **cancelled**: Agreement terminated
- **expired**: Deadline passed without completion

## Error Codes

- **u100**: Unauthorized access
- **u101**: Contract already exists
- **u102**: Contract not found
- **u103**: Invalid status transition
- **u104**: Insufficient payment amount
- **u105**: Invalid address format
- **u106**: Invalid input parameters
- **u107**: Platform maintenance mode
- **u108**: Deadline before start date
- **u109**: Rating out of range
- **u110**: Invalid evidence hash

## Configuration Variables

- **admin-wallet**: Platform administrator address
- **contracts-counter**: Total agreements created
- **is-platform-active**: Platform operational status
- **min-contract-amount**: Minimum agreement value (default: 1,000,000)
- **commission-rate**: Platform fee in basis points (default: 250 = 2.5%)

## Security Features

- Principal address validation
- Input parameter sanitization
- State transition verification
- Authorization checks on all state-changing operations
- Evidence hash validation for disputes
- Protection against self-contracting

## Usage Example

### Creating an Agreement

1. Client calls `establish-work-agreement` with project details
2. Provider calls `confirm-agreement-terms` to accept
3. Provider completes work and calls `deliver-completed-work`
4. Client reviews and calls `finalize-and-pay` to release funds

### Dispute Resolution

1. Either party calls `raise-agreement-dispute` with complaint and evidence
2. Admin reviews dispute details
3. Admin calls `arbitrate-dispute` with resolution decision
4. Funds distributed according to arbitration outcome

## Technical Requirements

- Clarity smart contract language
- Stacks blockchain
- Minimum payment amount enforced
- Valid principal addresses required
- Text content length validation