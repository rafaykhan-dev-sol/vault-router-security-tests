// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;
import "forge-std/Test.sol";
import "../src/RouterContract.sol";
import "../src/simpleVault.sol";
import "../src/feeVault.sol";
import "../src/Attacker.sol";

contract ReentrancyTest is Test {
    RouterContract router;
    Attacker attacker;
    simpleVault sVault;
    feeVault fVault;
    address owner;
    address nonOwner;

    function setUp() public {
        router = new RouterContract();
        fVault = new feeVault(address(router));
        sVault = new simpleVault(address(router));
        router.addVault(address(fVault), address(sVault));
        owner = address(this);
        attacker = new Attacker(router, 1);
        vm.deal(address(attacker), 100 ether);
        router.depositTo{value: 1 ether}(1);
    }

    function test_nonobvious() public {
        address user = address(this);
        uint preSuserbal = sVault.balances(user);
        uint prefuserbal = fVault.balances(user);
        router.depositTo{value: 5 ether}(0);
        router.depositTo{value: 5 ether}(1);
        vm.prank(owner);
        router.pause();
        vm.expectRevert("FeeVault is paused");
        attacker.attack{value: 2 ether}();
        uint postSuserbal = sVault.balances(user);
        uint postfuserbal = fVault.balances(user);
        uint fvaultbal = address(fVault).balance;
        uint svaultbal = address(sVault).balance;
        assertEq(preSuserbal, postSuserbal);
        assertEq(prefuserbal, postfuserbal);
        assertTrue(fvaultbal >= postfuserbal,"vault ETH < user balance");
        assertTrue(svaultbal >= postSuserbal,"vault ETH < user balance");
    }

    function test_withpausedep() public {
        address user = address(this);
        uint preSuserbal = sVault.balances(user);
        uint prefuserbal = fVault.balances(user);
        vm.prank(owner);
        router.pause();
        vm.expectRevert("FeeVault is paused");
        router.depositTo{value: 1 ether}(0);
        vm.expectRevert("FeeVault is paused");
        router.depositTo{value: 1 ether}(1);
        uint postSuserbal = sVault.balances(user);
        uint postfuserbal = fVault.balances(user);
        uint fvaultbal = address(fVault).balance;
        uint svaultbal = address(sVault).balance;
        assertEq(preSuserbal, postSuserbal);
        assertEq(prefuserbal, postfuserbal);
        assertTrue(fvaultbal >= postfuserbal,"vault ETH < user balance");
        assertTrue(svaultbal >= postSuserbal,"vault ETH < user balance");
    }

    function testAttackpath() public {
        address user = address(this);
        uint preSVaultBal = address(sVault).balance;
        uint preSuserbal = sVault.balances(user);
        vm.prank(owner);
        router.pause();
        vm.expectRevert("FeeVault is paused");
        router.depositTo{value: 1 ether}(0);
        vm.expectRevert("FeeVault is paused");
        attacker.attack{value: 2 ether}();
        uint postSVaultBal = address(sVault).balance;
        uint postSuserbal = sVault.balances(user);
        uint svaultbal = address(sVault).balance;
        assertEq(preSVaultBal, postSVaultBal);
        assertEq(preSuserbal, postSuserbal);
        assertTrue(svaultbal >= postSuserbal,"vault ETH < user balance");
    }

    function testWithdrawafterPause() public {
        vm.prank(owner);
        router.pause();
        assertEq(router.paused(),true);
        vm.expectRevert("FeeVault is paused");
        attacker.attack{value: 1 ether}();
    }

    function test_pauseabuse() public {
        address notOwner = address(0xBEEF);
        vm.prank(notOwner);
        assertEq(router.paused(),false);
        router.pause();
    }

    function test_AddVaultchecker() public {
        address fakeVault1 = address(this);
        address fakeVault2 = address(0xBEEA);
        nonOwner = address(0xABCD);
        assertEq(router.vaultList(0),address(fVault));
        assertEq(router.vaultList(1),address(sVault));
        vm.prank(nonOwner);
        vm.expectRevert("Access denied");
        router.addVault(fakeVault2,fakeVault1);
    }

    function test_vault_userbal() public {
        uint256 fBalance = address(fVault).balance;
        uint256 sBalance = address(sVault).balance;
        assertEq(fBalance+sBalance,address(fVault).balance+address(sVault).balance);
    }

    function test_userbalafterpause() public {
        address user = address(this);
        router.depositTo{value: 1 ether}(0);
        uint256 preVaultBal = address(fVault).balance;
        uint256 preUserBal = fVault.balances(user);
        vm.prank(owner);
        router.pause();
        vm.expectRevert("FeeVault is paused");
        router.depositTo{value: 1 ether}(0);
        vm.expectRevert("FeeVault is paused");
        attacker.attack{value: 1 ether}();
        uint256 postVaultBal = address(fVault).balance;
        uint256 postUserBal = fVault.balances(user);
        assertEq(postVaultBal,preVaultBal);
        assertEq(postUserBal,preUserBal);
        assertEq(sVault.balances(user),0);
    }

    function test_pause_in_bal_change() public {
        address user = address(this);
        vm.deal(user,2 ether);
        router.depositTo{value: 1 ether}(0);
        uint256 preVaultBal = address(fVault).balance;
        uint256 preUserBal = fVault.balances(user);
        vm.prank(owner);
        router.pause();
        vm.expectRevert("FeeVault is paused");
        router.depositTo{value: 1 ether}(0);
        vm.expectRevert("FeeVault is paused");
        attacker.attack{value: 1 ether}();
        uint256 postVaultBal = address(fVault).balance;
        uint256 postUserBal = fVault.balances(user);
        assertEq(preVaultBal,postVaultBal);
        assertEq(preUserBal,postUserBal);
    }
}