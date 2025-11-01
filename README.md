# Standup-Status-Translator

> Converts 'blocked by dependency' into 'waiting for inspiration' with confidence

## Overview

Standup-Status-Translator is a revolutionary blockchain-based system that transforms mundane project management communications into creative, poetic expressions. Built on the Stacks blockchain using Clarity smart contracts, this project bridges the gap between corporate jargon and artistic expression.

## Project Description

This smart contract system provides two core functionalities:

1. **Jira Haiku Generator**: Transforms sprint updates into beautiful 5-7-5 poetry format with burndown chart emojis
2. **Meeting-to-Email Compiler**: Intelligently detects meetings that could have been emails and automatically drafts the email version

## Contracts

### jira-haiku-generator

Turns technical sprint updates, blockers, and progress reports into traditional haiku format (5-7-5 syllable structure). Each generated haiku includes contextual burndown emojis to visualize progress at a glance.

**Features:**
- Sprint update submission
- Haiku generation with syllable validation
- Burndown emoji integration
- On-chain storage of poetic updates
- Retrieval of historical haikus

### meeting-to-email-compiler

Analyzes meeting metadata and content to determine if a meeting could have been an email. When detected, it automatically generates a concise email draft covering all key points.

**Features:**
- Meeting content analysis
- Email necessity scoring
- Automatic email draft generation
- Meeting history tracking
- Efficiency reporting

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet testing suite

## Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Standup-Status-Translator

# Run Clarinet check to verify contracts
clarinet check
```

## Usage

### Running Tests

```bash
clarinet test
```

### Deploying Contracts

```bash
clarinet deploy
```

## Contract Interaction

### Jira Haiku Generator

```clarity
;; Submit a sprint update
(contract-call? .jira-haiku-generator submit-sprint-update 
  "Blocked by backend API integration"
  u75
  u100)

;; Get generated haiku
(contract-call? .jira-haiku-generator get-haiku u1)
```

### Meeting-to-Email Compiler

```clarity
;; Analyze a meeting
(contract-call? .meeting-to-email-compiler analyze-meeting
  "Weekly status sync"
  u30
  "Updates from all team members")

;; Generate email draft
(contract-call? .meeting-to-email-compiler compile-to-email u1)
```

## Development

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Git for version control
- Node.js (for running tests)

### Project Structure

```
Standup-Status-Translator/
├── contracts/
│   ├── jira-haiku-generator.clar
│   └── meeting-to-email-compiler.clar
├── tests/
│   ├── jira-haiku-generator.test.ts
│   └── meeting-to-email-compiler.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License

## Author

Built with ❤️ using Clarity and Clarinet

## Contact

For questions and support, please open an issue on GitHub.

---

*"In sprints we toil hard / Blocked by dependencies now / Emails save the day"* 🔥
