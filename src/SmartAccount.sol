// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@account-abstraction/contracts/core/BaseAccount.sol";
import "@account-abstraction/contracts/interfaces/IEntryPoint.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/proxy/utils/UUPSUpgradeable.sol";

/**
 * @title SmartAccount
 * @notice ERC-4337 Smart Contract Wallet
 * Gasless transactions Paymaster ke zariye
 */
contract SmartAccount is
    BaseAccount,
    Ownable,
    Initializable,
    UUPSUpgradeable
{
    using ECDSA for bytes32;

    // ✅ EntryPoint contract
    IEntryPoint private immutable i_entryPoint;

    // ✅ Events
    event SmartAccountInitialized(
        IEntryPoint indexed entryPoint,
        address indexed owner
    );
    event TransactionExecuted(
        address indexed to,
        uint256 value,
        bytes data
    );

    // ✅ Errors
    error SmartAccount__NotFromEntryPoint();
    error SmartAccount__NotFromEntryPointOrOwner();
    error SmartAccount__CallFailed(bytes result);

    // ✅ Modifier
    modifier requireFromEntryPoint() {
        if(msg.sender != address(i_entryPoint))
            revert SmartAccount__NotFromEntryPoint();
        _;
    }

    modifier requireFromEntryPointOrOwner() {
        if(msg.sender != address(i_entryPoint) && msg.sender != owner())
            revert SmartAccount__NotFromEntryPointOrOwner();
        _;
    }

    // ✅ Constructor
    constructor(IEntryPoint _entryPoint) Ownable(msg.sender) {
        i_entryPoint = _entryPoint;
        _disableInitializers();
    }

    // ✅ Initialize (Factory se call hoga)
    function initialize(address _owner) public initializer {
        _transferOwnership(_owner);
        emit SmartAccountInitialized(i_entryPoint, _owner);
    }

    // ✅ ETH receive karo
    receive() external payable {}

    // ✅ Main execute function
    // EntryPoint ya Owner call kar sakta hai
    function execute(
        address dest,
        uint256 value,
        bytes calldata funcData
    ) external override requireFromEntryPointOrOwner {
        (bool success, bytes memory result) = dest.call{value: value}(funcData);
        if(!success) revert SmartAccount__CallFailed(result);
        emit TransactionExecuted(dest, value, funcData);
    }

    // ✅ Batch execute - multiple calls ek saath
    function executeBatch(
        address[] calldata dest,
        uint256[] calldata values,
        bytes[] calldata funcData
    ) external requireFromEntryPointOrOwner {
        require(
            dest.length == funcData.length && dest.length == values.length,
            "SmartAccount: Arrays mismatch"
        );
        for(uint256 i = 0; i < dest.length; i++) {
            (bool success, bytes memory result) = dest[i].call{value: values[i]}(funcData[i]);
            if(!success) revert SmartAccount__CallFailed(result);
        }
    }

    // ✅ Signature validate karo (ERC-4337 requirement)
    function _validateSignature(
        PackedUserOperation calldata userOp,
        bytes32 userOpHash
    ) internal view override returns (uint256 validationData) {
        // EIP-191 format mein hash banao
        bytes32 ethSignedHash = MessageHashUtils.toEthSignedMessageHash(userOpHash);

        // Signature se address recover karo
        address signer = ethSignedHash.recover(userOp.signature);

        // Owner hai toh valid
        if(signer != owner()) {
            return SIG_VALIDATION_FAILED;
        }
        return SIG_VALIDATION_SUCCESS;
    }

    // ✅ EntryPoint return karo
    function entryPoint() public view override returns (IEntryPoint) {
        return i_entryPoint;
    }

    // ✅ Nonce get karo
    function getNonce() public view override returns (uint256) {
        return i_entryPoint.getNonce(address(this), 0);
    }

    // ✅ Balance get karo
    function getDeposit() public view returns (uint256) {
        return i_entryPoint.balanceOf(address(this));
    }

    // ✅ EntryPoint mein ETH deposit karo
    function addDeposit() public payable {
        i_entryPoint.depositTo{value: msg.value}(address(this));
    }

    // ✅ UUPS upgrade
    function _authorizeUpgrade(address newImplementation)
        internal override onlyOwner {}
}