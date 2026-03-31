// Layout of Contract:
// version
// imports
// errors
// interfaces, libraries, contracts
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// view & pure functions

//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;
import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title A simple Raffle smart contract
 * @author Smith Aladela
 * @notice the contract is for creating a simple Raffle
 * @dev Implements chainlinks VRFv2.5
 */
contract Raffle is VRFConsumerBaseV2Plus {
    /**
     * errors
     */

    //state declarations
    enum RaffleState {
        OPEN,
        CALCULATING
    }

    //errors
    error Raffle_NotEnoughEth();
    error Raffle_transferfailed();
    error Raffle_NotOpen();
    error RaffleNotNeeded(
        uint256 currentBalance,
        uint256 playerslength,
        uint256 raffleState
    );

    //state variables
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;
    uint256 private immutable I_ENTRANCEFEE;
    uint256 private immutable I_INTERVAL;
    bytes32 private immutable S_KEYHASH;
    uint256 private immutable S_SUBSCRIPTIONID;
    uint32 private immutable I_CALLBACKGASLIMIT;
    bool private immutable S_NATIVEPAYMENT;
    address payable[] private sPlayers;
    uint256 private sLasttimestamp;
    address payable private sRecentwinner;
    RaffleState private sRafflestate;

    //Events
    event RaffleEntered(address indexed player);
    event winnerpicked(address indexed winner);
    event RequestedRaffleWinner(uint256 indexed requestId);

    constructor(
        uint256 entranceFee,
        uint256 interval,
        address _vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit,
        bool nativePayment
    ) VRFConsumerBaseV2Plus(_vrfCoordinator) {
        I_ENTRANCEFEE = entranceFee;
        I_INTERVAL = interval;
        S_KEYHASH = gasLane;
        S_SUBSCRIPTIONID = subscriptionId;
        I_CALLBACKGASLIMIT = callbackGasLimit;
        S_NATIVEPAYMENT = nativePayment;

        sLasttimestamp = block.timestamp;
        sRafflestate = RaffleState.OPEN;
    }

    function enterRaffle() external payable {
        //require(msg.value >= I_ENTRANCEFEE, "not enough ETH to enter raffle");
        //if (msg.value <I_ENTRANCEFEE, NotEnoughEth());
        if (msg.value < I_ENTRANCEFEE) {
            revert Raffle_NotEnoughEth();
        }
        sPlayers.push(payable(msg.sender));
        //1. makes migration easier,
        //2. makes front-end "indexing" easier
        emit RaffleEntered(msg.sender);
        if (sRafflestate != RaffleState.OPEN) {
            revert Raffle_NotOpen();
        }
    }

    //when should the winner be picked?
    /**
     * @dev the is the function that the Chainlink node will call to see if
     * the lottery is ready to have a winner picked
     *The following should be true in order for upkeepNeeded to be true:
     * 1. The time interval has passed between raffle rule
     * 2. The lottery is open
     * 3. The contract has ETH
     * 4. Implicitly, your subscription is funded with LINK
     * @param -Igonred
     * @return upKeepNeeded -true, if it's time to restart the lottery
     * @return
     */

    function checkUpkeep(
        bytes memory /*checkData*/
    ) public view returns (bool upKeepNeeded, bytes memory /*performData*/) {
        bool timePassed = (block.timestamp - sLasttimestamp) >= I_INTERVAL;
        bool isOpen = sRafflestate == RaffleState.OPEN;
        bool hasBalance = address(this).balance > 0;
        bool hasPlayers = sPlayers.length > 0;
        upKeepNeeded = timePassed && isOpen && hasBalance && hasPlayers;
        return (upKeepNeeded, "");
    }

    //1. get a random number
    //2. use that random number to pick a random winner
    //be automatically called

    function performUpkeep(bytes calldata /*performData*/) external {
        if ((block.timestamp - sLasttimestamp) < I_INTERVAL) {
            (bool upKeepNeeded, ) = checkUpkeep("");
            if (!upKeepNeeded) {
                revert RaffleNotNeeded(
                    address(this).balance,
                    uint256(sPlayers.length),
                    uint256(sRafflestate)
                );
            }
        }
        sRafflestate = RaffleState.CALCULATING;
        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient
            .RandomWordsRequest({
                keyHash: S_KEYHASH,
                subId: S_SUBSCRIPTIONID,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: I_CALLBACKGASLIMIT,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: S_NATIVEPAYMENT
                    })
                )
            });
        uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
        emit RequestedRaffleWinner(requestId);
        sLasttimestamp = block.timestamp;
    }

    /**
     * getter functions
     */
    function getEntranceFee() external view returns (uint256) {
        return I_ENTRANCEFEE;
    }

    //CEI: Checks, Effects, Interactions pattern
    function fulfillRandomWords(
        uint256 /* requestId*/,
        uint256[] calldata randomWords
    ) internal override {
        //checks
        //require

        //effects (internal contract state)
        uint256 indexOfwinner = randomWords[0] % sPlayers.length;
        address payable recentwinner = sPlayers[indexOfwinner];
        sRecentwinner = recentwinner;

        sRafflestate = RaffleState.OPEN;
        sPlayers = new address payable[](0);
        sLasttimestamp = block.timestamp;
        emit winnerpicked(sRecentwinner);

        //Interactions (external contract state)
        (bool success, ) = recentwinner.call{value: address(this).balance}("");
        if (!success) {
            revert Raffle_transferfailed();
        }
    }

    function getRaffleState() public view returns (RaffleState) {
        return sRafflestate;
    }

    function getPlayer(uint256 indexplayer) public view returns (address) {
        return sPlayers[indexplayer];
    }

    function getLasttimestamp() external view returns (uint256) {
        return sLasttimestamp;
    }

    function getRecentWinner() external view returns(address) {
        return sRecentwinner;
    }
}
