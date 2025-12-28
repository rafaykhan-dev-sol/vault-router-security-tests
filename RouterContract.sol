// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;
import "./IVault.sol";

contract RouterContract {
 address[] public vaultList;
 mapping(address => bool) public vaultExists;
 bool public paused;
 address public owner;
 address public auditor;

 constructor(){
  owner = msg.sender;
  auditor = msg.sender;
 }

 modifier onlyOwner() {
  require(msg.sender == owner,"access restricted");
  _;
 }

 modifier notPaused() {
  require(!paused, "FeeVault is paused");
  _;
 }

 modifier onlyAuditor(){
  require(msg.sender == auditor,"Access denied");
  _;
 }

 function pause() external onlyOwner {
  paused = true;
 }

 function unpause() external onlyOwner{
  paused = false;
 }

 event VaultAdded(address vault);
 event Deposited(address indexed user, uint vaultId, uint amount);
 event Withdrawn(address indexed user, uint vaultId, uint amount);

 function addVault(address simpleVault, address feeVault) external notPaused onlyAuditor {
  require(!vaultExists[simpleVault], "Vault already added");
  require(!vaultExists[feeVault], "Fee vault already added");
  vaultList.push(simpleVault);
  vaultExists[simpleVault] = true;
  vaultList.push(feeVault);
  vaultExists[feeVault] = true;
  emit VaultAdded(simpleVault);
  emit VaultAdded(feeVault);
 }

 function depositTo(uint vaultId) external payable notPaused {
  require(vaultId < vaultList.length, "insufficient Amount");
  address selectedVault = vaultList[vaultId];
  IVault(selectedVault).deposit{value: msg.value}();
  emit Deposited(msg.sender, vaultId, msg.value);
 }

 function withdrawFrom(uint vaultId, uint amount) external notPaused {
  require(vaultId < vaultList.length, "insufficient Amount");
  address selectedVault = vaultList[vaultId];
  IVault(selectedVault).withdraw(amount);
  emit Withdrawn(msg.sender, vaultId, amount);
 }

 function getVaultCount() external view returns (uint) {
  return vaultList.length;
 }
}