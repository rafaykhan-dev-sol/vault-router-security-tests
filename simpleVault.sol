// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;
import "./IVault.sol";
import "./RouterContract.sol";

contract simpleVault is IVault {
    mapping(address => uint) public balances;
    address[] public users;
    RouterContract public router;

    event Deposited(address indexed user, uint amount);
    event Withdrawn(address indexed user, uint amount);

    constructor(address _router) {
        router = RouterContract(_router);
    }

    function deposit() external payable {
        if(msg.value == 0) return; // allow 0 deposit safely
        require(!router.paused(), "FeeVault is paused");
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint amount) external {
        if(amount == 0) return; // allow 0 withdraw safely
        require(!router.paused(), "FeeVault is paused");
        require(balances[msg.sender] >= amount, "Insufficient balance");
        balances[msg.sender] -= amount;
        payable(msg.sender).transfer(amount);
    }

    function balanceOf(address user) external view override returns (uint) {
        return balances[user];
    }
}