// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import "openzeppelin-contracts/contracts/token/ERC20/extensions/IERC20Metadata.sol";

contract Vault {
    IERC20 public token;
    IERC20Metadata public tokenMetadata;
    uint256 public totalLiquidity;
    address public factory;
    address public vaultDeployer;
    uint256 public deploymentTime;
    
    // Mapping to store the balance of each user
    mapping(address => uint256) public balances;

    // Events for deposits and withdrawals
    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);

    // Constructor to initialize the vault with the token address and deployer address
    constructor(address _token, address _deployer) {
        token = IERC20(_token);
        tokenMetadata = IERC20Metadata(_token);
        factory = msg.sender;
        vaultDeployer = _deployer;
        deploymentTime = block.timestamp;
    }

    // Function to deposit tokens into the vault
    function deposit(uint256 amount) external {
        require(amount > 0, "Amount must be greater than 0");
        require(token.transferFrom(msg.sender, address(this), amount), "Transfer failed");
        balances[msg.sender] += amount;
        totalLiquidity += amount;
        emit Deposit(msg.sender, amount);
    }

    // Function to withdraw tokens from the vault
    function withdraw(uint256 amount) external {
        require(amount > 0, "Amount must be greater than 0");
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        totalLiquidity -= amount;
        require(token.transfer(msg.sender, amount), "Transfer failed");
        emit Withdraw(msg.sender, amount);
    }


    // Function to get the token details (name, symbol, decimals)
    function getTokenDetails() external view returns (string memory name, string memory symbol, uint8 decimals) {
        return (tokenMetadata.name(), tokenMetadata.symbol(), tokenMetadata.decimals());
    }
}
