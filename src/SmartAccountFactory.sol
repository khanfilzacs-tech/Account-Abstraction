// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/utils/Create2.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import "./SmartAccount.sol";

/**
 * @title SmartAccountFactory
 * @notice Smart Accounts deploy karne ke liye
 * CREATE2 use karta hai deterministic addresses ke liye
 */
contract SmartAccountFactory {

    // ✅ Implementation contract
    SmartAccount public immutable accountImplementation;

    // ✅ Events
    event AccountCreated(
        address indexed account,
        address indexed owner,
        uint256 salt
    );

    constructor(IEntryPoint _entryPoint) {
        accountImplementation = new SmartAccount(_entryPoint);
    }

    // ✅ Naya account create karo
    function createAccount(
        address owner,
        uint256 salt
    ) public returns (SmartAccount ret) {
        address addr = getAddress(owner, salt);
        uint256 codeSize = addr.code.length;

        // Agar already deploy hai toh wahi return karo
        if(codeSize > 0) {
            return SmartAccount(payable(addr));
        }

        // Proxy deploy karo
        ret = SmartAccount(
            payable(
                new ERC1967Proxy{salt: bytes32(salt)}(
                    address(accountImplementation),
                    abi.encodeCall(SmartAccount.initialize, (owner))
                )
            )
        );

        emit AccountCreated(address(ret), owner, salt);
    }

    // ✅ Address calculate karo deploy se pehle
    function getAddress(
        address owner,
        uint256 salt
    ) public view returns (address) {
        return Create2.computeAddress(
            bytes32(salt),
            keccak256(
                abi.encodePacked(
                    type(ERC1967Proxy).creationCode,
                    abi.encode(
                        address(accountImplementation),
                        abi.encodeCall(SmartAccount.initialize, (owner))
                    )
                )
            )
        );
    }
}