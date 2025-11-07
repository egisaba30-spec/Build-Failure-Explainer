# Build Failure Explainer

A comprehensive smart contract system built on Stacks blockchain using Clarity that analyzes CI/CD build failures, clusters errors to identify root causes, and suggests targeted code fixes.

## Overview

Build Failure Explainer is a decentralized system designed to help developers quickly diagnose and resolve continuous integration failures. The system consists of two core contracts that work together to provide intelligent error analysis and actionable fix suggestions.

## Architecture

### Core Contracts

#### 1. Log Root Causer (`log-root-causer.clar`)
Analyzes build logs and error messages to identify the probable root cause of failures by clustering related errors and determining their severity and impact.

**Key Features:**
- Error clustering and categorization
- Root cause identification
- Severity assessment
- Impact analysis
- Historical error tracking

#### 2. Fix Snippet Suggester (`fix-snippet-suggester.clar`)
Generates minimal code diffs and test updates based on identified root causes, providing developers with actionable fix suggestions.

**Key Features:**
- Automated fix generation
- Minimal diff creation
- Test update suggestions
- Code snippet management
- Fix validation and tracking

## Smart Contract Functions

### Log Root Causer Contract

- **submit-error-log**: Submit build error logs for analysis
- **cluster-errors**: Group related errors together
- **identify-root-cause**: Determine the underlying cause of failures
- **get-error-severity**: Retrieve severity level of errors
- **get-cluster-info**: Access information about error clusters

### Fix Snippet Suggester Contract

- **generate-fix-snippet**: Create code fixes based on error analysis
- **submit-test-update**: Propose test modifications
- **validate-fix**: Verify suggested fixes
- **get-fix-history**: Retrieve previous fix suggestions
- **apply-fix-snippet**: Mark fixes as applied

## Use Cases

1. **Automated CI/CD Analysis**: Automatically process build failures and provide insights
2. **Developer Assistance**: Help developers quickly understand and fix build issues
3. **Pattern Recognition**: Identify recurring error patterns across builds
4. **Knowledge Base**: Build a repository of errors and their solutions
5. **Team Collaboration**: Share error analysis and fixes across development teams

## Technical Details

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Design Pattern**: Modular, single-responsibility contracts
- **Data Storage**: On-chain error logs and fix suggestions
- **Access Control**: Principal-based authorization

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Build-Failure-Explainer

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check contracts
clarinet check

# Run local devnet
clarinet integrate
```

## Contract Deployment

Contracts can be deployed to Stacks testnet or mainnet using Clarinet deployment plans. Ensure you configure your deployment settings in the appropriate environment files under `settings/`.

## Testing

The project includes comprehensive test suites for both contracts. Run tests using:

```bash
npm test
```

## Security Considerations

- All functions include appropriate authorization checks
- Input validation prevents malformed data
- Principal-based access control ensures only authorized users can submit data
- Immutable error logs maintain audit trail
- Gas-optimized operations prevent resource exhaustion

## Roadmap

- [ ] Enhanced machine learning integration for pattern recognition
- [ ] Support for multiple programming languages and frameworks
- [ ] Integration with popular CI/CD platforms (GitHub Actions, GitLab CI, Jenkins)
- [ ] Web dashboard for visualizing error trends
- [ ] Community-driven fix suggestions

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License

## Contact

For questions, issues, or suggestions, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
