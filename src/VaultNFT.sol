//SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";
import "openzeppelin-contracts/contracts/utils/Base64.sol";
import "openzeppelin-contracts/contracts/token/ERC20/extensions/IERC20Metadata.sol";

contract VaultNFT is ERC721 {
    uint256 public tokenIdCounter;
    
    // Mapping from tokenId to vault details
    mapping(uint256 => VaultDetails) public vaultDetails;
    
    struct VaultDetails {
        address vaultAddress;
        address tokenAddress;
        string tokenName;
        string tokenSymbol;
        uint8 tokenDecimals;
        uint256 initialDeposit;
        uint256 deploymentTime;
        address deployer;
    }

    event VaultNFTMinted(uint256 indexed tokenId, address indexed vault, address indexed deployer);

    constructor() ERC721("Vault NFT", "VNFT") {}

    function mint(
        address to,
        address vaultAddress,
        address tokenAddress,
        string memory tokenName,
        string memory tokenSymbol,
        uint8 tokenDecimals,
        uint256 initialDeposit
    ) external returns (uint256) {
        uint256 tokenId = tokenIdCounter;
        
        vaultDetails[tokenId] = VaultDetails({
            vaultAddress: vaultAddress,
            tokenAddress: tokenAddress,
            tokenName: tokenName,
            tokenSymbol: tokenSymbol,
            tokenDecimals: tokenDecimals,
            initialDeposit: initialDeposit,
            deploymentTime: block.timestamp,
            deployer: to
        });
        
        _safeMint(to, tokenId);
        tokenIdCounter++;
        
        emit VaultNFTMinted(tokenId, vaultAddress, to);
        return tokenId;
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(ownerOf(tokenId) != address(0), "ERC721Metadata: URI query for nonexistent token");
        
        VaultDetails memory details = vaultDetails[tokenId];
        
        string memory svg = generateSVG(tokenId, details);
        string memory json = Base64.encode(bytes(string(abi.encodePacked(
            '{"name": "Vault #', uint2str(tokenId), 
            '", "description": "A vault for ', details.tokenSymbol,
            ' token with ', formatDecimals(details.initialDeposit, details.tokenDecimals),
            ' deposited.", "image": "data:image/svg+xml;base64,', 
            Base64.encode(bytes(svg)), '"}'
        ))));

        return string(abi.encodePacked("data:application/json;base64,", json));
    }

    function generateSVG(uint256 tokenId, VaultDetails memory details) internal pure returns (string memory) {
        string memory formattedAmount = formatDecimals(details.initialDeposit, details.tokenDecimals);
        
        return string(abi.encodePacked(
            '<svg xmlns="http://www.w3.org/2000/svg" width="400" height="500" viewBox="0 0 400 500">',
            '<defs>',
            '<linearGradient id="grad" x1="0%" y1="0%" x2="100%" y2="100%">',
            '<stop offset="0%" style="stop-color:#ec4899;stop-opacity:1" />',
            '<stop offset="100%" style="stop-color:#f472b6;stop-opacity:1" />',
            '</linearGradient>',
            '<filter id="shadow" x="-50%" y="-50%" width="200%" height="200%">',
            '<feDropShadow dx="0" dy="4" stdDeviation="3" flood-opacity="0.3"/>',
            '</filter>',
            '</defs>',
            
            // Background with gradient
            '<rect width="100%" height="100%" fill="url(#grad)"/>',
            '<rect x="20" y="20" width="360" height="460" rx="20" fill="rgba(255,255,255,0.1)" filter="url(#shadow)"/>',
            
            // Title
            '<text x="200" y="60" font-size="32" font-weight="600" fill="white" text-anchor="middle" font-family="sans-serif">Vault #', uint2str(tokenId), '</text>',
            
            // Token Name
            '<text x="200" y="120" font-size="20" fill="rgba(255,255,255,0.9)" text-anchor="middle" font-family="sans-serif">',
            details.tokenName, '</text>',
            
            // Symbol with badge
            '<circle cx="200" cy="160" r="35" fill="rgba(255,255,255,0.2)"/>',
            '<text x="200" y="168" font-size="24" font-weight="bold" fill="white" text-anchor="middle" font-family="sans-serif">',
            details.tokenSymbol, '</text>',
            
            // Amount Deposited label
            '<text x="200" y="240" font-size="12" fill="rgba(255,255,255,0.7)" text-anchor="middle" font-family="sans-serif">AMOUNT DEPOSITED</text>',
            '<text x="200" y="300" font-size="28" font-weight="bold" fill="white" text-anchor="middle" font-family="sans-serif">',
            "200 USDC", '</text>',
            '<text x="200" y="330" font-size="16" fill="rgba(255,255,255,0.8)" text-anchor="middle" font-family="sans-serif">',
            details.tokenSymbol, '</text>',
            
            // Footer
            '<text x="200" y="450" font-size="11" fill="rgba(255,255,255,0.6)" text-anchor="middle" font-family="monospace">',
            shortenAddress(details.deployer), '</text>',
            
            '</svg>'
        ));
    }

    function formatDecimals(uint256 amount, uint8 decimals) internal pure returns (string memory) {
        if (amount == 0) return "0";
        
        uint256 divisor = 10 ** uint256(decimals);
        uint256 wholePart = amount / divisor;
        uint256 decimalPart = amount % divisor;
        
        if (decimalPart == 0) {
            return uint2str(wholePart);
        }
        
        string memory decimalStr = uint2str(decimalPart);
        uint256 decimalLength = bytes(decimalStr).length;
        
        // Pad with zeros if needed
        for (uint256 i = decimalLength; i < decimals; i++) {
            decimalStr = string(abi.encodePacked("0", decimalStr));
        }
        
        // Trim trailing zeros
        bytes memory decimalBytes = bytes(decimalStr);
        uint256 endIndex = decimalBytes.length;
        while (endIndex > 0 && decimalBytes[endIndex - 1] == "0") {
            endIndex--;
        }
        
        if (endIndex == 0) {
            return uint2str(wholePart);
        }
        
        bytes memory trimmedDecimal = new bytes(endIndex);
        for (uint256 i = 0; i < endIndex; i++) {
            trimmedDecimal[i] = decimalBytes[i];
        }
        
        return string(abi.encodePacked(uint2str(wholePart), ".", string(trimmedDecimal)));
    }

    function shortenAddress(address addr) internal pure returns (string memory) {
        // Simple shortened address format like "0x1a2b...c3d4"
        // Get address as uint, then extract first and last bytes
        uint256 addrInt = uint256(uint160(addr));
        
        // Get first byte (most significant)
        uint8 first = uint8(addrInt >> 152); // shift 152 bits to get first byte
        
        // Get last byte (least significant)  
        uint8 last = uint8(addrInt & 0xFF);
        
        bytes memory result = new bytes(8);
        result[0] = bytes1('0');
        result[1] = bytes1('x');
        result[2] = hexDigit(first >> 4);
        result[3] = hexDigit(first & 0x0f);
        result[4] = bytes1('.');
        result[5] = bytes1('.');
        result[6] = hexDigit(last >> 4);
        result[7] = hexDigit(last & 0x0f);
        
        return string(result);
    }

    function hexDigit(uint8 value) internal pure returns (bytes1) {
        if (value < 10) {
            return bytes1(uint8(48 + value)); // '0' = 48
        }
        return bytes1(uint8(97 + value - 10)); // 'a' = 97
    }

    function uint2str(uint256 _i) internal pure returns (string memory str) {
        if (_i == 0) {
            return "0";
        }
        uint256 j = _i;
        uint256 length;
        while (j != 0) {
            length++;
            j /= 10;
        }
        bytes memory bstr = new bytes(length);
        uint256 k = length - 1;
        while (_i != 0) {
            bstr[k--] = bytes1(uint8(48 + _i % 10));
            _i /= 10;
        }
        str = string(bstr);
    }
}
