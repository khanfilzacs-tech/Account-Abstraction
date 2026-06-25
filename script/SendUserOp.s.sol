// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {SmartAccount} from "../src/SmartAccount.sol";
import {IEntryPoint} from "@account-abstraction/contracts/interfaces/IEntryPoint.sol";
import {PackedUserOperation} from "@account-abstraction/contracts/interfaces/PackedUserOperation.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

contract SendUserOp is Script {
    using ECDSA for bytes32;

    // ✅ Deployed Addresses
    address constant ENTRY_POINT   = 0x0000000071727De22E5E9d8BAf0edAc6f37da032;
    address constant SMART_ACCOUNT = 0xfea2c908f3D16237e9fBb5a1A07493A8cDb26c02;
    address constant PAYMASTER     = 0x44dDa81076b1020af880EbA97F65dD0388D675D8;

    // ✅ Target — kahan ETH bhejna hai
    address constant TARGET = 0xb356a4D3235e961933DFDBDE264ab657B6961F58;
    uint256 constant VALUE  = 0; // 0 ETH — sirf test call

    function run() external {
        uint256 ownerKey = vm.envUint("PRIVATE_KEY");
        address owner    = vm.addr(ownerKey);

        IEntryPoint entryPoint = IEntryPoint(ENTRY_POINT);

        console.log("=========================================");
        console.log("Sending Gasless UserOperation...");
        console.log("Owner       :", owner);
        console.log("SmartAccount:", SMART_ACCOUNT);
        console.log("Paymaster   :", PAYMASTER);
        console.log("=========================================");

        // ✅ Nonce get karo
        uint256 nonce = entryPoint.getNonce(SMART_ACCOUNT, 0);
        console.log("Nonce:", nonce);

        // ✅ CallData banao
        bytes memory callData = abi.encodeCall(
            SmartAccount.execute,
            (TARGET, VALUE, "")
        );

        // ✅ Paymaster data banao
        bytes memory paymasterAndData = abi.encodePacked(
            PAYMASTER,
            uint128(100000), // verification gas
            uint128(100000)  // post op gas
        );

        // ✅ UserOperation banao
        PackedUserOperation memory userOp = PackedUserOperation({
            sender: SMART_ACCOUNT,
            nonce: nonce,
            initCode: hex"",
            callData: callData,
            accountGasLimits: bytes32(
                abi.encodePacked(uint128(300000), uint128(300000))
            ),
            preVerificationGas: 100000,
            gasFees: bytes32(
                abi.encodePacked(uint128(1 gwei), uint128(1 gwei))
            ),
            paymasterAndData: paymasterAndData,
            signature: hex""
        });

        // ✅ Hash calculate karo
        bytes32 userOpHash = entryPoint.getUserOpHash(userOp);
        console.log("UserOpHash calculated");

        // ✅ EIP-191 format mein sign karo
        bytes32 digest = MessageHashUtils.toEthSignedMessageHash(userOpHash);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerKey, digest);
        userOp.signature = abi.encodePacked(r, s, v);
        console.log("Signature created");

        // ✅ EntryPoint ko submit karo
        PackedUserOperation[] memory ops = new PackedUserOperation[](1);
        ops[0] = userOp;

        vm.startBroadcast(ownerKey);
        entryPoint.handleOps{gas: 1_500_000}(ops, payable(owner));
        vm.stopBroadcast();

        console.log("=========================================");
        console.log("UserOperation Submitted!");
        console.log("Gas paid by: Paymaster");
        console.log("Owner ETH used: 0");
        console.log("=========================================");
    }
}