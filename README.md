# Vault Factory System

A decentralized vault factory that creates isolated vaults for any ERC20 token using CREATE2 for deterministic deployment. Each vault creation mints an NFT with fully onchain art displaying vault details including token information and deposited amounts.

## Features

- **CREATE2 Deployment**: Deterministic vault addresses based on token and deployer
- **Onchain NFT Art**: Each vault deployment mints an NFT with SVG art showing:
  - Vault ID
  - Token name and symbol
  - Amount deposited
  - Deployer address (shortened)
  - Deployment timestamp
  - Vault address (shortened)
- **ERC20 Token Support**: Works with any ERC20 token, real mainnet tokens in testing
- **Multi-user Deposits**: Multiple users can deposit liquidity into the same vault
- **Simple Architecture**: Clean, maintainable code focused on core functionality

## Contracts

### VaultFactory.sol
Factory contract that:
- Deploys new vaults using CREATE2
- Tracks vault-to-token mappings
- Mints NFTs for vault creators
- Maintains registry of all deployed vaults

**Key Functions:**
- `createVault(address token, uint256 initialDeposit)`: Creates vault with initial deposit
- `createVaultWithoutDeposit(address token)`: Creates vault without deposit
- `getVault(address token)`: Get vault address for a token
- `getVaultCount()`: Total vaults deployed
- `getDeployerVaults(address deployer)`: Vaults created by specific deployer

### Vault.sol
Isolated vault contract for individual tokens:
- Manages token liquidity
- Tracks user balances
- Supports deposits and withdrawals
- Stores vault metadata (token, deployer, deployment time)

**Key Functions:**
- `deposit(uint256 amount)`: Deposit token to vault
- `withdraw(uint256 amount)`: Withdraw token from vault
- `getTokenDetails()`: Retrieve token metadata (name, symbol, decimals)

### VaultNFT.sol
ERC721 NFT contract with onchain SVG art:
- Mints NFT for each vault creation
- Stores vault details on-chain
- Generates dynamic SVG art in tokenURI
- Displays formatted token amounts with proper decimal handling

**Key Features:**
- Dynamic SVG generation with vault information
- Proper decimal formatting for token amounts
- Shortened address display in SVG
- Gradient background design

## Testing with Mainnet Fork

Tests use Ethereum mainnet fork with real token addresses:
- **USDC**: 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48 (6 decimals)
- **DAI**: 0x6B175474E89094C44Da98b954EedeAC495271d0F (18 decimals)
- **USDT**: 0xdAC17F958D2ee523a2206206994597C13D831ec7 (6 decimals)

### Running Tests

```bash
# Run all tests with mainnet fork
forge test

# Run specific test
forge test --match test_CreateVaultAndMintNFT

# Run with verbose output
forge test -vv

# Run with trace output
forge test -vvv
```

### Test Cases
- `test_CreateVaultAndMintNFT`: Verify vault creation and NFT minting
- `test_DepositToVault`: Test token deposits to vault
- `test_WithdrawFromVault`: Test token withdrawals
- `test_MultipleVaultsForDifferentTokens`: Verify multiple vaults for different tokens
- `test_VaultNFTMetadata`: Verify NFT metadata generation
- `test_DepositMultipleAccounts`: Test multiple users in one vault
- `test_DeterministicVaultAddresses`: Verify CREATE2 determinism

## Usage Example

### Create a Vault for a Token

```solidity
// Create vault for USDC
uint256 depositAmount = 1000e6; // 1000 USDC
IERC20(USDC).approve(address(factory), depositAmount);
(address vaultAddress, uint256 nftId) = factory.createVault(USDC, depositAmount);

// User receives NFT with vault details
```

### Deposit to Existing Vault

```solidity
Vault vault = Vault(vaultAddress);
uint256 amount = 500e6; // 500 USDC
IERC20(USDC).approve(vaultAddress, amount);
vault.deposit(amount);
```

### Withdraw from Vault

```solidity
vault.withdraw(250e6); // Withdraw 250 USDC
```

## Project Structure

```
src/
├── Vault.sol           # Individual vault contract
├── VaultFactory.sol    # Factory for deploying vaults
└── VaultNFT.sol        # ERC721 NFT with onchain art

test/
└── Vault.t.sol         # Tests with mainnet fork

script/
└── Vault.s.sol         # Deployment script
```

## Build and Deploy

### Build
```bash
forge build
```

### Deploy (to testnet)
```bash
forge script script/Vault.s.sol --rpc-url <RPC_URL> --private-key <PRIVATE_KEY> --broadcast
```

### Local Testing with Anvil
```bash
# Start anvil with mainnet fork
anvil --fork-url https://eth-mainnet.g.alchemy.com/v2/demo

# In another terminal, run tests
forge test --fork-url http://localhost:8545
```

## Configuration

Update `.env.example` with your RPC endpoints:
```
MAINNET_RPC_URL=https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY
ETHERSCAN_KEY=YOUR_ETHERSCAN_KEY
```

## Security Considerations

- **Re-entrancy**: Vault uses standard ERC20 transfer patterns
- **Overflow/Underflow**: Using Solidity ^0.8.13 (has built-in overflow protection)
- **Token Safety**: Always verify token address before creating vault
- **Create2**: Vault addresses are deterministic based on token and deployer

## Gas Optimization

The current implementation prioritizes simplicity over gas optimization. For production:
- Consider batching operations
- Optimize SVG generation
- Implement proxy patterns for cheaper deployments

## Future Enhancements

- [ ] Vault interest/yield mechanism
- [ ] Dynamic NFT art updates based on vault state
- [ ] Multi-signature vault management
- [ ] Vault performance tracking
- [ ] Integration with yield protocols
- [ ] Governance for vault parameters

## License

UNLICENSED

## References

- [Foundry Documentation](https://book.getfoundry.sh/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [EIP-1014: CREATE2](https://eips.ethereum.org/EIPS/eip-1014)

$ forge script script/Counter.s.sol:CounterScript --rpc-url <your_rpc_url> --private-key <your_private_key>
```

### Cast

```shell
$ cast <subcommand>
```

### Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```
