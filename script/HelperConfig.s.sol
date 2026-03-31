//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "test/mocks/LinkToken.sol";

abstract contract CodeConstants {
    /* VRF mock values */
    uint96 public MockBaseFee = 0.25 ether;
    uint96 public MockGaspriceLink = 1e9; // 0.000000001 Link per gas

    //LINK
    int256 public MockWeiPerUnitLink = 4e15; // 1 LINK per ETH

    uint256 public constant ETH_SEPOLIA_CHAIN_ID = 11155111;
    uint256 public constant LOCAL_CHAINID = 31337;
}

contract HelperConfig is CodeConstants, Script {
    error Helperconfig__invalidChainId();

    struct NetworkConfig {
        uint256 entranceFee;
        uint256 interval;
        uint256 subscriptionId;
        uint32 callbackGasLimit;
        address vrfCoordinator;
        bytes32 gasLane;
        bool nativePayment;
        address link;
        address account;
    }

    NetworkConfig public localnetworkconfig;
    mapping(uint256 chainId => NetworkConfig) public networkconfigs;

    constructor() {
        networkconfigs[ETH_SEPOLIA_CHAIN_ID] = getSepoliaEthConfig();
    }

    function getConfigBychainId(
        uint256 chainId
    ) public returns (NetworkConfig memory) {
        if (networkconfigs[chainId].vrfCoordinator != address(0)) {
            return networkconfigs[chainId];
        } else if (chainId == LOCAL_CHAINID) {
            return getOrcreatanvilEthconfig();
        } else {
            revert Helperconfig__invalidChainId();
        }
    }

    function getConfig() public returns (NetworkConfig memory) {
        return getConfigBychainId(block.chainid);
    }

    function getSepoliaEthConfig() public pure returns (NetworkConfig memory) {
        return
            NetworkConfig({
                entranceFee: 0.01 ether,
                interval: 30, //30 secs
                vrfCoordinator: 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B,
                gasLane: 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae,
                callbackGasLimit: 500000, //500k gas
                subscriptionId: 32799444805419112567038354326137724328819142277053893356495138942237884229810,
                nativePayment: false,
                link: 0x779877A7B0D9E8603169DdbD7836e478b4624789,
                account: 0x3C387B27f345103654Ce8E27489b9ccf7314C17e
            });
    }

    function getOrcreatanvilEthconfig() public returns (NetworkConfig memory) {
        //check if we set an active network config
        if (localnetworkconfig.vrfCoordinator != address(0)) {
            return localnetworkconfig;
        }

        //deploy mocks and such

        vm.startBroadcast();
        VRFCoordinatorV2_5Mock vrfCoordinatorV2_5Mock = new VRFCoordinatorV2_5Mock(
                MockBaseFee,
                MockGaspriceLink,
                MockWeiPerUnitLink
            );
        LinkToken linkToken = new LinkToken();
        vm.stopBroadcast();

        localnetworkconfig = NetworkConfig({
            entranceFee: 0.01 ether,
            interval: 30, //30 secs
            vrfCoordinator: address(vrfCoordinatorV2_5Mock),
            gasLane: 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae,
            callbackGasLimit: 500000, //500k gas
            subscriptionId: 0,
            nativePayment: false,
            link: address(linkToken),
            account: 0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38
        });
        return localnetworkconfig;
    }
}
