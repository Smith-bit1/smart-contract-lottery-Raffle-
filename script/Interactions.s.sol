//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {HelperConfig, CodeConstants} from "script/HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "test/mocks/LinkToken.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";

contract CreateSubscription is Script, CodeConstants {
    function createsubscriptionConfig() public returns (uint256, address) {
        HelperConfig helperconfig = new HelperConfig();
        address vrfCoordinator = helperconfig.getConfig().vrfCoordinator;
        address account = helperconfig.getConfig().account;
        (uint256 subId, ) = createSubscription(vrfCoordinator, account);
        return (subId, vrfCoordinator);
    }

    function createSubscription(
        address _vrfCoordinator, address account
    ) public returns (uint256, address) {
        console.log("creating subscription on chain id: ", block.chainid);
        vm.startBroadcast(account);
        uint256 subId = VRFCoordinatorV2_5Mock(_vrfCoordinator)
            .createSubscription();
        vm.stopBroadcast();
        console.log("subscription is is :", subId);
        console.log("please update the subscription id in your helper config");
        return (subId, _vrfCoordinator);
    }

    function run() public {
        createsubscriptionConfig();
    }
}

contract FundSubscription is Script {
    uint256 public constant FUND_AMOUNT = 3 ether; // 3 LINK
    uint256 public constant LOCAL_CHAINID = 31337;

    function FundsubscriptionConfig() public {
        HelperConfig helperconfig = new HelperConfig();
        address vrfCoordinator = helperconfig.getConfig().vrfCoordinator;
        uint256 subId = helperconfig.getConfig().subscriptionId;
        address linkToken = helperconfig.getConfig().link;
        address account = helperconfig.getConfig().account;
        fundsubscription(vrfCoordinator, subId, linkToken, account);
    }

    function fundsubscription(
        address vrfCoordinator,
        uint256 subId,
        address linkToken, address account
    ) public {
        console.log("Funding subscription: ", subId);
        console.log("Using VRF Coordinator: ", vrfCoordinator);
        console.log("On Chainid : ", block.chainid);

        if (block.chainid == LOCAL_CHAINID) {
            vm.startBroadcast();
            VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(
                subId,
                FUND_AMOUNT * 100
            );
            vm.stopBroadcast();
        } else {
            vm.startBroadcast(account);
            LinkToken(linkToken).transferAndCall(
                vrfCoordinator,
                FUND_AMOUNT,
                abi.encode(subId)
            );
            vm.stopBroadcast();
        }
    }

    function run() external {
        FundsubscriptionConfig();
    }
}

contract AddConsumer is Script {
    function AddConsumerUsingConfig(address mostrecentdeploy) public {
        HelperConfig helperConfig = new HelperConfig();
        uint256 subId = helperConfig.getConfig().subscriptionId;
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        address account = helperConfig.getConfig().account;
        addConsumer(mostrecentdeploy, vrfCoordinator, subId, account);
    }

    function addConsumer(
        address contractToAddtoVrf,
        address vrfCoordinator,
        uint256 subId, address account
    ) public {
        console.log("Adding consumer contract: ", contractToAddtoVrf);
        console.log("to vrfCoordiantor, ", vrfCoordinator);
        console.log("On chain: ", block.chainid);
        vm.startBroadcast(account);
        VRFCoordinatorV2_5Mock(vrfCoordinator).addConsumer(
            subId,
            contractToAddtoVrf
        );

        vm.stopBroadcast();
    }

    function run() external {
        address mostrecentdeploy = DevOpsTools.get_most_recent_deployment(
            "Raffle",
            block.chainid
        );
        AddConsumerUsingConfig(mostrecentdeploy);
    }
}
