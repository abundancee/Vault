// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "./Vault.sol";
import "./VaultNFT.sol";
import "openzeppelin-contracts/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import "openzeppelin-contracts/contracts/utils/Create2.sol";

contract VaultFactory {
    VaultNFT public nft;
    
    // Mapping from token address to vault address
    mapping(address => address) public tokenToVault;
    
    // Array of all vaults created
    address[] public allVaults;
    
    // Mapping to track vault deployers
    mapping(address => address[]) public deployerVaults;

    // Event emitted when a new vault is created
    event VaultCreated(
        address indexed vaultAddress,
        address indexed tokenAddress,
        address indexed deployer,
        uint256 nftTokenId
    );

    // Constructor to deploy the VaultNFT contract
    constructor() {
        nft = new VaultNFT();
    }

    //Create a new vault for a specific token with an initial deposit
    function createVault(address token, uint256 initialDeposit) external returns (address vaultAddress, uint256 nftId) {
        require(token != address(0), "Invalid token address");
        require(initialDeposit > 0, "Initial deposit must be greater than 0");
        require(tokenToVault[token] == address(0), "Vault already exists for this token");

        // Create deterministic salt using token and msg.sender
        bytes32 salt = keccak256(abi.encodePacked(token, msg.sender));

        // Deploy vault using CREATE2
        bytes memory bytecode = abi.encodePacked(
            type(Vault).creationCode,
            abi.encode(token, msg.sender)
        );

        // Deploy the vault contract
        vaultAddress = Create2.deploy(0, salt, bytecode);

        // Store vault reference
        tokenToVault[token] = vaultAddress;
        allVaults.push(vaultAddress);
        deployerVaults[msg.sender].push(vaultAddress);

        // Get token metadata
        IERC20Metadata tokenMetadata = IERC20Metadata(token);
        string memory tokenName = tokenMetadata.name();
        string memory tokenSymbol = tokenMetadata.symbol();
        uint8 tokenDecimals = tokenMetadata.decimals();

        // Transfer token from caller to vault first
        require(
            IERC20(token).transferFrom(msg.sender, vaultAddress, initialDeposit),
            "Token transfer failed"
        );

        // Mint NFT for the vault with vault details
        nftId = nft.mint(
            msg.sender,
            vaultAddress,
            token,
            tokenName,
            tokenSymbol,
            tokenDecimals,
            initialDeposit
        );

        emit VaultCreated(vaultAddress, token, msg.sender, nftId);

        return (vaultAddress, nftId);
    }

   
   // Create a new vault for a specific token without an initial deposit (for testing purposes)
    function createVaultWithoutDeposit(address token) external returns (address vaultAddress, uint256 nftId) {
        require(token != address(0), "Invalid token address");
        require(tokenToVault[token] == address(0), "Vault already exists for this token");

        // Create deterministic salt
        bytes32 salt = keccak256(abi.encodePacked(token, msg.sender));

        // Deploy vault using CREATE2
        bytes memory bytecode = abi.encodePacked(
            type(Vault).creationCode,
            abi.encode(token, msg.sender)
        );

        vaultAddress = Create2.deploy(0, salt, bytecode);

        // Store vault reference
        tokenToVault[token] = vaultAddress;
        allVaults.push(vaultAddress);
        deployerVaults[msg.sender].push(vaultAddress);

        // Get token metadata
        IERC20Metadata tokenMetadata = IERC20Metadata(token);
        string memory tokenName = tokenMetadata.name();
        string memory tokenSymbol = tokenMetadata.symbol();
        uint8 tokenDecimals = tokenMetadata.decimals();

        // Mint NFT for the vault (with 0 initial deposit)
        nftId = nft.mint(
            msg.sender,
            vaultAddress,
            token,
            tokenName,
            tokenSymbol,
            tokenDecimals,
            0
        );

        emit VaultCreated(vaultAddress, token, msg.sender, nftId);

        return (vaultAddress, nftId);
    }

    // Function to get vault address by token address
    function getVault(address token) external view returns (address) {
        return tokenToVault[token];
    }

  // Function to get total number of vaults created
    function getVaultCount() external view returns (uint256) {
        return allVaults.length;
    }

    // Function to get all vaults deployed by a specific deployer
    function getDeployerVaults(address deployer) external view returns (address[] memory) {
        return deployerVaults[deployer];
    }

   // Function to get vault address at a specific index
    function getVaultAt(uint256 index) external view returns (address) {
        require(index < allVaults.length, "Index out of bounds");
        return allVaults[index];
    }
}
