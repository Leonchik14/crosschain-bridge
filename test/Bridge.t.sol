// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {BridgeToken} from "../src/BridgeToken.sol";
import {Bridge} from "../src/Bridge.sol";

contract BridgeTest is Test {
    BridgeToken tokenA;
    BridgeToken tokenB;
    Bridge bridgeA;
    Bridge bridgeB;

    address user = address(0x111);
    address relayer = address(0x222);

    function setUp() public {
        tokenA = new BridgeToken("BridgeToken", "BRG");
        tokenB = new BridgeToken("BridgeToken", "BRG");

        bridgeA = new Bridge(address(tokenA));
        bridgeB = new Bridge(address(tokenB));

        tokenA.grantRole(tokenA.MINT_ROLE(), address(bridgeA));
        tokenB.grantRole(tokenB.MINT_ROLE(), address(bridgeB));

        bridgeB.grantRole(bridgeB.RELAY_ROLE(), relayer);

        tokenA.grantRole(tokenA.MINT_ROLE(), address(this));
        tokenA.mint(user, 1000 ether);
    }

    function test_DepositAndRedeem() public {
        vm.startPrank(user);
        tokenA.approve(address(bridgeA), 500 ether);
        bytes32 depositId = bridgeA.deposit(user, 500 ether, uint64(block.chainid + 1));
        vm.stopPrank();

        assertEq(tokenA.balanceOf(user), 500 ether);

        vm.prank(relayer);
        bridgeB.redeem(depositId, user, 500 ether);
        assertEq(tokenB.balanceOf(user), 500 ether);

        vm.prank(relayer);
        vm.expectRevert(bytes("already processed"));
        bridgeB.redeem(depositId, user, 500 ether);
    }
}
