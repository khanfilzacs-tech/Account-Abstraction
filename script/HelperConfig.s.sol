// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {IEntryPoint} from "@account-abstraction/contracts/interfaces/IEntryPoint.sol";

contract HelperConfig is Script {

    struct NetworkConfig {
        address entryPoint;
        address account;
    }

    // ✅ Sepolia EntryPoint (Official ERC-4337)
    address constant SEPOLIA_ENTRY_POINT =
        0x0000000071727De22E5E9d8BAf0edAc6f37da032;

    NetworkConfig public activeConfig;

    constructor() {
        if(block.chainid == 11155111) {
            activeConfig = getSepoliaConfig();
        } else {
            activeConfig = getAnvilConfig();
        }
    }

    function getSepoliaConfig()
        public view returns (NetworkConfig memory)
    {
        return NetworkConfig({
            entryPoint: SEPOLIA_ENTRY_POINT,
            account: msg.sender
        });
    }

    function getAnvilConfig()
        public returns (NetworkConfig memory)
    {
        // Local ke liye mock EntryPoint deploy karo
        return NetworkConfig({
            entryPoint: address(0),
            account: msg.sender
        });
    }
}