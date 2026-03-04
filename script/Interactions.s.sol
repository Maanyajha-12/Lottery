//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import {Script, console} from "forge-std/Script.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {
    VRFCoordinatorV2_5Mock
} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

contract createSubscription is Script {
    function createSubscriptionUsingConfig() public returns (uint256, address) {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        (uint256 subId, address vrfCoordinator) = createSubscription(
            vrfCoordinator
        );
        return (subId, vrfCoordinator);
    }
    //createsubscription function that takes the address of the VRF coordinator as an argument, creates a subscription using the VRFCoordinatorV2_5Mock contract, and returns the subscription ID and the VRF coordinator address.

    function createSubscription(
        address vrfCoordinator
    ) public returns (uint256, address) {
        vm.startBroadcast();
        uint256 subId = VRFCoordinatorV2_5Mock(vrfCoordinator)
            .createSubscription();
        vm.stopBroadcast();
        return (subId, vrfCoordinator);
        console.log("Subscription ID:", subId);
        console.log("VRF Coordinator Address:", vrfCoordinator);
    }

    function run() public {
        createSubscriptionUsingConfig();
    }
}

//the fund subscription takes the address of the VRF coordinator, the subscription ID, and the amount of ether to fund the subscription with as arguments, and funds the subscription using the VRFCoordinatorV2_5Mock contract.

contract FundSubscription is Script {
    uint256 public constant FUND_AMOUNT = 3 ether; //it is 3LINK
    function fundSubscriptionUsingConfig() public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        uint256 subscriptionId = helperConfig.getConfig().subscriptionId;
        fundSubscription(vrfCoordinator, subscriptionId, FUND_AMOUNT);
    }

    function fundSubscription(
        address vrfCoordinator,
        uint256 subId,
        uint96 amount
    ) public {
        vm.startBroadcast();
        VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(subId, amount);
        vm.stopBroadcast();
        console.log(
            "Funded subscription with ID:",
            subId,
            "with amount:",
            amount
        );
    }
}
