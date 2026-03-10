// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../src/Vault.sol";
import {VaultFactory} from "../src/VaultFactory.sol";
import {VaultNFT} from "../src/VaultNFT.sol";
import {IERC20} from "openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {IERC721Receiver} from "openzeppelin-contracts/contracts/token/ERC721/IERC721Receiver.sol";

contract VaultTest is Test, IERC721Receiver {
    VaultFactory public factory;
    VaultNFT public nft;
    
    // Mainnet token addresses
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F;
    address constant USDT = 0xdAC17F958D2ee523a2206206994597C13D831ec7;
    
    // Test account
    address constant TEST_ACCOUNT = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;

    function setUp() public {
        // Fork mainnet at a recent block
        vm.createSelectFork("https://eth-mainnet.g.alchemy.com/v2/QTEw-JgEnGaogINhUVHnK", 19_000_000);
        
        // Deploy factory
        factory = new VaultFactory();
        nft = factory.nft();
    }

    function onERC721Received(address, address, uint256, bytes calldata) public pure override returns (bytes4) {
        return this.onERC721Received.selector;
    }

    function test_CreateVaultAndMintNFT() public {
        // Get initial NFT count
        uint256 initialNFTCount = nft.tokenIdCounter();
        
        // Give test account USDC balance
        deal(USDC, address(this), 10000e6);
        
        // Create a vault for USDC 
        uint256 usdcAmount = 200e6; // 200 USDC (USDC has 6 decimals)
        IERC20(USDC).approve(address(factory), usdcAmount);
        
        // Create vault
        (address vaultAddress, uint256 nftId) = factory.createVault(USDC, usdcAmount);
        
        // Verify vault was created
        assertEq(factory.tokenToVault(USDC), vaultAddress);
        
        // Verify NFT was minted
        assertEq(nft.balanceOf(address(this)), 1);
        assertEq(nftId, initialNFTCount);
        
        // Verify vault details are stored
        (address storedVault, address tokenAddr,,,,,, address deployer) = nft.vaultDetails(nftId);
        assertEq(storedVault, vaultAddress);
        assertEq(tokenAddr, USDC);
        assertEq(deployer, address(this));
    }

    function test_DepositToVault() public {
        // Give test account USDC balance
        deal(USDC, address(this), 10000e6);
        
        // Create vault first
        (address vaultAddress,) = factory.createVaultWithoutDeposit(USDC);
        Vault vault = Vault(vaultAddress);
        
        // Deposit to vault
        uint256 depositAmount = 500e6; // 500 USDC
        IERC20(USDC).approve(vaultAddress, depositAmount);
        vault.deposit(depositAmount);
        
        // Verify deposit
        assertEq(vault.balances(address(this)), depositAmount);
        assertEq(vault.totalLiquidity(), depositAmount);
    }

    function test_WithdrawFromVault() public {
        // Give test account USDC balance
        deal(USDC, address(this), 10000e6);
        
        // Create vault and deposit
        (address vaultAddress,) = factory.createVaultWithoutDeposit(USDC);
        Vault vault = Vault(vaultAddress);
        
        uint256 depositAmount = 1000e6;
        IERC20(USDC).approve(vaultAddress, depositAmount);
        vault.deposit(depositAmount);
        
        // Withdraw
        uint256 withdrawAmount = 300e6;
        vault.withdraw(withdrawAmount);
        
        // Verify withdrawal
        assertEq(vault.balances(address(this)), depositAmount - withdrawAmount);
        assertEq(vault.totalLiquidity(), depositAmount - withdrawAmount);
    }

    function test_MultipleVaultsForDifferentTokens() public {
        // Give test account token balance
        deal(USDC, address(this), 10000e6);
        deal(DAI, address(this), 10000e18);
        
        // Create vaults for different tokens
        IERC20(USDC).approve(address(factory), 1000e6);
        (address usdcVault,) = factory.createVaultWithoutDeposit(USDC);
        
        IERC20(DAI).approve(address(factory), 1000e18);
        (address daiVault,) = factory.createVaultWithoutDeposit(DAI);
        
        // Verify both vaults exist
        assertEq(factory.getVault(USDC), usdcVault);
        assertEq(factory.getVault(DAI), daiVault);
        assertNotEq(usdcVault, daiVault);
        
        // Verify vault count
        assertEq(factory.getVaultCount(), 2);
    }

    function test_VaultNFTMetadata() public {
        // Give test account USDC balance
        deal(USDC, address(this), 10000e6);
        
        // Create vault
        uint256 usdcAmount = 200e6;
        IERC20(USDC).approve(address(factory), usdcAmount);
        (, uint256 nftId) = factory.createVault(USDC, usdcAmount);
        
        // Get token URI
        string memory uri = nft.tokenURI(nftId);
        
        // Verify URI contains expected data
        assertTrue(bytes(uri).length > 0);
        assertTrue(keccak256(bytes(uri)) != keccak256(bytes("")));
    }

    function test_DepositMultipleAccounts() public {
        // Give test account USDC balance
        deal(USDC, address(this), 10000e6);
        deal(USDC, TEST_ACCOUNT, 10000e6);
        
        (address vaultAddress,) = factory.createVaultWithoutDeposit(USDC);
        Vault vault = Vault(vaultAddress);
        
        // Deposit from account 1 (this contract)
        uint256 amount1 = 500e6;
        IERC20(USDC).approve(vaultAddress, amount1);
        vault.deposit(amount1);
        
        // Deposit from account 2
        address account2 = TEST_ACCOUNT;
        uint256 amount2 = 300e6;
        vm.startPrank(account2);
        IERC20(USDC).approve(vaultAddress, amount2);
        vault.deposit(amount2);
        vm.stopPrank();
        
        // Verify balances
        assertEq(vault.balances(address(this)), amount1);
        assertEq(vault.balances(account2), amount2);
        assertEq(vault.totalLiquidity(), amount1 + amount2);
    }

    function test_GetDeployerVaults() public {
        // Give test account USDC balance
        deal(USDC, address(this), 10000e6);
        deal(DAI, address(this), 10000e18);
        
        // Create multiple vaults by same deployer
        factory.createVaultWithoutDeposit(USDC);
        
        factory.createVaultWithoutDeposit(DAI);
        
        // Get vaults for this contract
        address[] memory vaults = factory.getDeployerVaults(address(this));
        
        // Verify the factory tracks vaults
        assertEq(factory.getVaultCount(), 2);
        assertEq(vaults.length, 2);
    }

    function test_DeterministicVaultAddresses() public {
        // Give test account USDC balance
        deal(USDC, address(this), 10000e6);
        deal(DAI, address(this), 10000e18);
        
        // Create vault with sender A
        IERC20(USDC).approve(address(factory), 1000e6);
        (address vault1,) = factory.createVaultWithoutDeposit(USDC);
        
        // Try to create again from the same sender - should fail with "Vault already exists"
        IERC20(USDC).approve(address(factory), 1000e6);
        vm.expectRevert("Vault already exists for this token");
        factory.createVaultWithoutDeposit(USDC);
        
        // But we can create for different token from same deployer
        IERC20(DAI).approve(address(factory), 1000e18);
        (address vault2,) = factory.createVaultWithoutDeposit(DAI);
        assertNotEq(vault1, vault2);
    }
}

