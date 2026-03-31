//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {Raffle} from "src/Raffle.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {CreateSubscription, FundSubscription, AddConsumer} from "script/Interactions.s.sol";

contract DeployRaffle is Script {
    function run() external {
        deploycontract();
    }

    function deploycontract() public returns (Raffle, HelperConfig) {
        HelperConfig helperconfig = new HelperConfig();
        //local -> deploy mock to get local config
        //sepolia -> get sepolia config
        HelperConfig.NetworkConfig memory config = helperconfig.getConfig();

        if (config.subscriptionId == 0) {
            CreateSubscription createSub = new CreateSubscription();
            (config.subscriptionId, config.vrfCoordinator) = createSub
                .createSubscription(config.vrfCoordinator, config.account);
        }

        //fund it
        FundSubscription fundsub = new FundSubscription();
        fundsub.fundsubscription(
            config.vrfCoordinator,
            config.subscriptionId,
            config.link, config.account
        );

        vm.startBroadcast(config.account);
        Raffle raffle = new Raffle(
            config.entranceFee,
            config.interval,
            config.vrfCoordinator,
            config.gasLane,
            config.subscriptionId,
            config.callbackGasLimit,
            config.nativePayment
        );
        vm.stopBroadcast();

        AddConsumer addconsumer = new AddConsumer();
        addconsumer.addConsumer(
            address(raffle),
            config.vrfCoordinator,
            config.subscriptionId, config.account
        );
        return (raffle, helperconfig);
    }
}
