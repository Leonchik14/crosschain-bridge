// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import {AccessControl} from "openzeppelin-contracts/contracts/access/AccessControl.sol";
import {ERC20Burnable} from "openzeppelin-contracts/contracts/token/ERC20/extensions/ERC20Burnable.sol";

interface IBridgedMintable {
    function mint(address to, uint256 amount) external;
}

contract Bridge is AccessControl {
    bytes32 public constant RELAY_ROLE = keccak256("RELAY_ROLE");
    uint64 public immutable CHAIN_ID;
    uint256 public nonce;

    address public immutable TOKEN;
    mapping(bytes32 => bool) public processed;

    event Deposit(
        bytes32 indexed depositId,
        address indexed from,
        address indexed to,
        uint256 amount,
        uint64 srcChainId,
        uint64 dstChainId,
        address token
    );

    event Redeemed(bytes32 indexed depositId, address indexed to, uint256 amount, address token);

    constructor(address token) {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        TOKEN = token;
        CHAIN_ID = uint64(block.chainid);
    }

    function deposit(address to, uint256 amount, uint64 dstChainId) external returns (bytes32 depositId) {
        require(amount > 0, "amount=0");
        ERC20Burnable(TOKEN).burnFrom(msg.sender, amount);

        depositId = keccak256(
            abi.encodePacked(CHAIN_ID, address(this), nonce++, msg.sender, to, amount, dstChainId, TOKEN)
        );

        emit Deposit(depositId, msg.sender, to, amount, CHAIN_ID, dstChainId, TOKEN);
    }

    function redeem(bytes32 depositId, address to, uint256 amount) external onlyRole(RELAY_ROLE) {
        require(!processed[depositId], "already processed");
        processed[depositId] = true;
        IBridgedMintable(TOKEN).mint(to, amount);
        emit Redeemed(depositId, to, amount, TOKEN);
    }
}
