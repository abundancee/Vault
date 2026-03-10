// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "forge-std/Script.sol";
import {console2} from "forge-std/console2.sol";
import {VaultFactory} from "../src/VaultFactory.sol";
import {Vault} from "../src/Vault.sol";
import {VaultNFT} from "../src/VaultNFT.sol";
import {IERC20} from "openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";

contract VaultDeploymentScript is Script {
    VaultFactory public factory;
    
    // Mainnet token addresses (can be used with mainnet fork)
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F;
    address constant USDT = 0xdAC17F958D2ee523a2206206994597C13D831ec7;

    function setUp() public {}

    function run() public {
        vm.startBroadcast();

        // Deploy the factory
        factory = new VaultFactory();
        
        console2.log("Factory deployed at:", address(factory));
        console2.log("NFT deployed at:", address(factory.nft()));

        // Optional: Create vaults for popular tokens
        // Note: This requires the caller to have sufficient tokens and have approved them

        vm.stopBroadcast();
    }

    function createVaultsForTokens() public {
        vm.startBroadcast();

        // Create USDC vault with an initial 200 USDC deposit (6 decimals)
        uint256 usdcInitialDeposit = 200e6;
        IERC20(USDC).approve(address(factory), usdcInitialDeposit);
        factory.createVault(USDC, usdcInitialDeposit);
        console2.log("USDC vault created at:", factory.getVault(USDC));

        factory.createVaultWithoutDeposit(DAI);
        console2.log("DAI vault created at:", factory.getVault(DAI));

        factory.createVaultWithoutDeposit(USDT);
        console2.log("USDT vault created at:", factory.getVault(USDT));

        vm.stopBroadcast();
    }
}

