// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {SmartAccount} from "../src/SmartAccount.sol";
import {SmartAccountFactory} from "../src/SmartAccountFactory.sol";
import {Paymaster} from "../src/Paymaster.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {IEntryPoint} from "@account-abstraction/contracts/interfaces/IEntryPoint.sol";

contract DeploySmartAccount is Script {

    function run() external returns (
        SmartAccount,
        SmartAccountFactory,
        Paymaster,
        HelperConfig
    ) {
        HelperConfig config = new HelperConfig();
        (address entryPoint, address owner) = config.activeConfig();

        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);

        console.log("=========================================");
        console.log("Deploying Account Abstraction System...");
        console.log("Deployer  :", deployer);
        console.log("EntryPoint:", entryPoint);
        console.log("=========================================");

        vm.startBroadcast(deployerKey);

        // Factory deploy
        SmartAccountFactory factory = new SmartAccountFactory(
            IEntryPoint(entryPoint)
        );
        console.log("Factory deployed:", address(factory));

        // Smart Account create
        SmartAccount account = factory.createAccount(deployer, 0);
        console.log("SmartAccount deployed:", address(account));

        // Paymaster deploy
        Paymaster paymaster = new Paymaster(
            IEntryPoint(entryPoint)
        );
        console.log("Paymaster deployed:", address(paymaster));

        // Paymaster fund karo
        paymaster.deposit{value: 0.01 ether}();
        console.log("Paymaster funded");

        // Paymaster stake karo
        paymaster.addStake{value: 0.01 ether}(86400);
        console.log("Paymaster staked");

        // Account allow karo
        paymaster.allowAccount(address(account), 0.005 ether);
        console.log("Account allowed");

        vm.stopBroadcast();

        console.log("=========================================");
        console.log("Deployment Complete!");
        console.log("Factory  :", address(factory));
        console.log("Account  :", address(account));
        console.log("Paymaster:", address(paymaster));
        console.log("=========================================");

        return (account, factory, paymaster, config);
    }
}