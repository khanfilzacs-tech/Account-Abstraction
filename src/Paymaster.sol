// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@account-abstraction/contracts/interfaces/IEntryPoint.sol";
import "@account-abstraction/contracts/interfaces/IPaymaster.sol";
import "@account-abstraction/contracts/interfaces/PackedUserOperation.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title Paymaster
 * @notice Gas fees sponsor karta hai
 * BasePaymaster nahi use kiya — Direct implement kiya
 */
contract Paymaster is IPaymaster, Ownable {

    IEntryPoint public immutable entryPoint;

    mapping(address => bool) public allowedAccounts;
    mapping(address => uint256) public sponsorshipLimit;
    mapping(address => uint256) public usedSponsorship;

    uint256 public constant DEFAULT_LIMIT = 0.01 ether;
    bool private _allowAll = false;

    event AccountAllowed(address indexed account, uint256 limit);
    event AccountDisallowed(address indexed account);
    event GasSponsored(address indexed account, uint256 gasUsed);

    error Paymaster__NotEntryPoint();
    error Paymaster__AccountNotAllowed(address account);
    error Paymaster__LimitExceeded(address account);

    modifier onlyEntryPoint() {
        if(msg.sender != address(entryPoint))
            revert Paymaster__NotEntryPoint();
        _;
    }

    constructor(IEntryPoint _entryPoint) Ownable(msg.sender) {
        entryPoint = _entryPoint;
    }

    // ✅ Account allow karo
    function allowAccount(
        address account,
        uint256 limit
    ) external onlyOwner {
        allowedAccounts[account] = true;
        sponsorshipLimit[account] = limit == 0 ? DEFAULT_LIMIT : limit;
        emit AccountAllowed(account, sponsorshipLimit[account]);
    }

    // ✅ Account disallow karo
    function disallowAccount(address account) external onlyOwner {
        allowedAccounts[account] = false;
        emit AccountDisallowed(account);
    }

    // ✅ Open sponsorship
    function setAllowAll(bool allowed) external onlyOwner {
        _allowAll = allowed;
    }

    // ✅ ERC-4337 required function
    function validatePaymasterUserOp(
        PackedUserOperation calldata userOp,
        bytes32 userOpHash,
        uint256 maxCost
    ) external onlyEntryPoint returns (bytes memory context, uint256 validationData) {
        address sender = userOp.sender;

        if(!_allowAll) {
            if(!allowedAccounts[sender])
                revert Paymaster__AccountNotAllowed(sender);

            if(usedSponsorship[sender] + maxCost > sponsorshipLimit[sender])
                revert Paymaster__LimitExceeded(sender);
        }

        context = abi.encode(sender, maxCost);
        validationData = 0;
    }

    // ✅ ERC-4337 required function
    function postOp(
        PostOpMode mode,
        bytes calldata context,
        uint256 actualGasCost,
        uint256 actualUserOpFeePerGas
    ) external onlyEntryPoint {
        (address sender,) = abi.decode(context, (address, uint256));

        if(!_allowAll) {
            usedSponsorship[sender] += actualGasCost;
        }

        emit GasSponsored(sender, actualGasCost);
    }

    // ✅ ETH deposit karo EntryPoint mein
    function deposit() external payable {
        entryPoint.depositTo{value: msg.value}(address(this));
    }

    // ✅ ETH withdraw karo
    function withdrawTo(
        address payable to,
        uint256 amount
    ) external onlyOwner {
        entryPoint.withdrawTo(to, amount);
    }

    // ✅ Balance check
    function getDeposit() external view returns (uint256) {
        return entryPoint.balanceOf(address(this));
    }

    // ✅ Stake karo EntryPoint mein (Paymaster requirement)
    function addStake(uint32 unstakeDelaySec) external payable onlyOwner {
        entryPoint.addStake{value: msg.value}(unstakeDelaySec);
    }

    receive() external payable {}
}