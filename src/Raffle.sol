//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import {
    VRFConsumerBaseV2Plus
} from "../lib/chainlink-brownie-contracts/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {
    VRFV2PlusClient
} from "../lib/chainlink-brownie-contracts/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title Raffle
 * @author ..
 * @notice A simple raffle contract where users can enter by paying a fee, and a winner is randomly selected to receive the entire prize pool.
 * @dev This contract is for demonstration purposes and should not be used in production without proper security
 */

contract Raffle is VRFConsumerBaseV2Plus {
    error Raffle__NotEnoughETHEntered();
    error Raffle__TransferFailed();
    error Raffle__NotOpen();
    error Raffle__NotEnoughTimePassed();
    error Raffle__UpkeepNotNeeded(
        uint256 currentBalance,
        uint256 numPlayers,
        uint256 raffleState
    );

    //type declaration
    enum RaffleState {
        OPEN, //0
        CALCULATING //1
    }

    uint32 private constant NUM_WORDS = 1;
    uint16 private constant REQUESTCONFIRMATIONS = 3;
    uint32 private constant numWords = 1;
    uint256 private immutable i_entranceFee;
    bytes32 private immutable i_keyHash;
    uint32 private immutable i_callbackGasLimit;
    uint256 private immutable i_interval;
    uint256 private immutable i_subscriptionId;
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;
    RaffleState private s_raffleState;
    address payable[] private s_players; //storage variable, can be modified, so we use s_ prefix

    event RaffleEntered(address indexed player);
    event WinnerPicked(address indexed winner);
    event RequestedRaffleWinner(uint256 indexed requestId);

    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval; //duration of lottery in seconds
        i_keyHash = gasLane;
        i_callbackGasLimit = callbackGasLimit;
        i_subscriptionId = subscriptionId;

        s_lastTimeStamp = block.timestamp; //to keep track of when the last lottery was drawn
        s_raffleState = RaffleState.OPEN;
    }

    function enterRaffle() external payable {
        //require(msg.value >= i_entranceFee, "Not enough ETH to enter the raffle");
        //string is expensive, so we can use custom errors instead of require statements with strings
        if (msg.value < i_entranceFee) {
            revert Raffle__NotEnoughETHEntered();
            //require(msg.value >= i_entranceFee, NotEnoughETHEntered());can also be used but cannot be compiled everywhere
        }

        if (s_raffleState != RaffleState.OPEN) {
            revert Raffle__NotOpen();
        }
        s_players.push(payable(msg.sender));
        //to add the participant to the raffle
        emit RaffleEntered(msg.sender);
    }

    //this will choose random no.,pick the winner and has to be called automatically after certain time interval

    function checkUpkeep(
        bytes memory /* checkData */
    ) public view returns (bool upkeepNeeded, bytes memory /* performData */) {
        bool timeHasPassed = ((block.timestamp - s_lastTimeStamp) > i_interval);
        bool isOpen = s_raffleState == RaffleState.OPEN;
        bool hasPlayers = s_players.length > 0;
        bool hasBalance = address(this).balance > 0;
        upkeepNeeded = (timeHasPassed && isOpen && hasPlayers && hasBalance);
        return (upkeepNeeded, "0x0");
    }
    //this is the function that chainlink nodes will call to check if lottery is ready to have winner picked
    //upkeepNeeded will be true if enough time has passed, there are players in the raffle and the raffle is open
    //contract has eth and implicitly your subscription has link
    //@return upkeepNeeded true if the lottery is ready to have a winner picked, false otherwise

    function performUpkeep(bytes calldata /* performData */) external {
        (bool upkeepNeeded, ) = checkUpkeep("");
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(
                address(this).balance,
                s_players.length,
                uint256(s_raffleState)
            );
        }
        //check if enough time has passed
        if (block.timestamp - s_lastTimeStamp < i_interval) {
            revert Raffle__NotEnoughTimePassed();
        }

        s_raffleState = RaffleState.CALCULATING; //raffle closed for new entries

        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient.RandomWordsRequest({
                keyHash: i_keyHash,
                subId: i_subscriptionId,
                requestConfirmations: REQUESTCONFIRMATIONS,
                callbackGasLimit: i_callbackGasLimit,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    //set native payments to true
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            });
        uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
            }

    //check
    //effect (internal contract state changes)
    //Intractions (external calls to other contracts)

    function fulfillRandomWords(
        uint256, /* requestId */
        uint256[] calldata randomWords
    ) internal override {
        uint256 indexOfWinner = randomWords[0] % s_players.length;
        address payable recentWinner = s_players[indexOfWinner];

        s_recentWinner = recentWinner;
        s_raffleState = RaffleState.OPEN; //rwe will reset the raffle for the next round
        s_players = new address payable[](0); //reset the players array
        s_lastTimeStamp = block.timestamp; //reset the timestamp for the next round

        (bool success, ) = recentWinner.call{value: address(this).balance}("");
        if (!success) {
            revert Raffle__TransferFailed();
        }
        emit WinnerPicked(recentWinner);
    }

    //getter functions
    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }
    function getRaffleState() external view returns (RaffleState) {
        return s_raffleState;
    }
}
