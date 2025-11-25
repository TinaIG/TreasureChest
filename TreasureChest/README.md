# TreasureChest - Quest-Based Wealth Accumulation Protocol

A gamified Clarity smart contract for the Stacks blockchain that transforms traditional savings into an adventure-themed treasure collection system with quest objectives and bonus loot rewards.

## Overview

TreasureChest reimagines wealth accumulation as an exciting quest where users become adventurers collecting treasure into personal chests. Set quest objectives, gather loot regularly, track your progress, and earn bonus rewards from the guild master for consistent engagement.

## Key Features

### Adventure Mechanics
- **Personal Treasure Chests**: Each adventurer opens their own secure chest with customizable quest parameters
- **Quest Objectives**: Set treasure collection goals to complete your financial quests
- **Loot Collection System**: Regular treasure deposits with configurable intervals
- **Auto-Compound Option**: Enable automatic reinvestment of bonus loot
- **Chest Sealing**: Lock your chest to prevent unplanned treasure additions

### Treasure Management
- **Secure Deposits**: Add STX tokens as "loot" to your treasure chest
- **Controlled Extractions**: Withdraw treasure with a configurable extraction tax (default: 1%)
- **Progress Tracking**: Real-time quest completion percentage and remaining treasure needed
- **Quest Journal**: Complete history of all treasure collections, extractions, and bonuses

### Guild System
- **Guild Master Bonuses**: Contract administrator can award bonus loot to active adventurers
- **Performance Rewards**: Incentivize consistent treasure collection habits
- **Transparent Records**: All bonuses logged in the quest journal

## Contract Architecture

### Data Structures

**Treasure Chests Map**
```clarity
{ adventurer: principal } → {
  chest-title: string,
  quest-objective: uint,
  treasure-stored: uint,
  loot-increment: uint,
  loot-interval-blocks: uint,
  last-loot-block: uint,
  chest-opened-block: uint,
  chest-accessible: bool,
  auto-compound-enabled: bool
}
```

**Adventurer Records**
- Total treasure collected
- Total treasure extracted
- Cumulative bonus loot received

**Quest Journal**
- Timestamped adventure logs
- Entry categorization (collection/quest-complete/bonus)
- Complete audit trail per adventurer

## Usage Guide

### Opening Your Treasure Chest

```clarity
(contract-call? .treasure-chest open-chest 
  "Dragon Hoard"        ;; chest title
  u100000000            ;; quest objective (100 STX)
  u5000000              ;; loot increment (5 STX)
  u144                  ;; interval (approx. 1 day in blocks)
  true                  ;; auto-compound enabled
)
```

### Collecting Loot

```clarity
(contract-call? .treasure-chest collect-loot u5000000) ;; Collect 5 STX
```

### Checking Quest Progress

```clarity
(contract-call? .treasure-chest calculate-quest-completion tx-sender)
;; Returns: { completion-rate: uint, treasure-needed: uint }
```

### Extracting Treasure

```clarity
(contract-call? .treasure-chest extract-treasure u10000000) ;; Extract 10 STX
;; Note: Subject to extraction tax (default 1%)
```

### Updating Quest Goals

```clarity
(contract-call? .treasure-chest update-quest-objective u150000000) ;; New objective: 150 STX
```

### Sealing/Unsealing Your Chest

```clarity
(contract-call? .treasure-chest toggle-chest-access)
;; Seals chest if open, opens if sealed
```

## Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-chest-info` | Retrieve complete chest information |
| `get-adventurer-records` | View lifetime collection/extraction stats |
| `get-journal-entry` | Fetch specific quest journal entry |
| `calculate-quest-completion` | Get current quest completion percentage |
| `get-extraction-tax` | Query current extraction tax rate |
| `get-journal-entries` | Get total number of journal entries |
| `get-block-height` | Get current blockchain height |

## Guild Master Functions

### Grant Bonus Loot
```clarity
(contract-call? .treasure-chest grant-bonus-loot 
  'SP1234...ABCD        ;; recipient adventurer
  u2000000              ;; bonus amount (2 STX)
)
```

### Modify Extraction Tax
```clarity
(contract-call? .treasure-chest modify-extraction-tax u200) ;; Set to 2% (200 basis points)
;; Maximum allowed: 10% (1000 basis points)
```

## Security Features

- **Access Control**: Guild master functions restricted to contract deployer
- **Input Validation**: All parameters verified for valid ranges
- **State Verification**: Chest existence and accessibility checked before operations
- **Balance Protection**: Prevents over-extraction with treasure availability checks
- **Tax Limitations**: Extraction tax capped at 10% maximum
- **Unique Chests**: One chest per adventurer to prevent conflicts

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-master-only` | Operation requires guild master privileges |
| u101 | `err-chest-not-found` | Treasure chest does not exist for this adventurer |
| u102 | `err-chest-already-exists` | Adventurer already has an open chest |
| u103 | `err-insufficient-treasure` | Not enough treasure for extraction |
| u104 | `err-invalid-parameter` | Invalid parameter value provided |
| u105 | `err-chest-sealed` | Chest is currently sealed/inaccessible |
| u106 | `err-unauthorized-access` | Caller not authorized for this action |

## Gameplay Strategies

### The Disciplined Collector
- Set realistic quest objectives
- Collect loot regularly at your defined interval
- Keep chest accessible for consistent deposits
- Aim for quest completion bonuses

### The Treasure Hoarder
- Set ambitious long-term objectives
- Maximize loot collection
- Enable auto-compound for bonus multipliers
- Minimize extractions to grow your hoard

### The Strategic Extractor
- Balance collection and extraction
- Time extractions to minimize tax impact
- Adjust quest objectives as financial needs change
- Monitor completion rates for optimal extraction points

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin-secured)
- **Language**: Clarity
- **Token**: STX (native Stacks token)
- **Tax Basis**: Basis points (1% = 100 basis points)
- **Block Time**: ~10 minutes average (Bitcoin anchored)
- **Theme**: Fantasy adventure/treasure hunting

## Best Practices

1. **Name Your Quest**: Choose meaningful chest titles for motivation
2. **Set Achievable Goals**: Start with realistic quest objectives
3. **Collect Regularly**: Establish consistent loot collection habits
4. **Track Progress**: Use read-only functions to monitor quest completion
5. **Plan Extractions**: Consider the extraction tax when withdrawing treasure
6. **Seal When Needed**: Lock your chest during volatile market conditions
7. **Secure Your Keys**: Maintain control of your adventurer principal
