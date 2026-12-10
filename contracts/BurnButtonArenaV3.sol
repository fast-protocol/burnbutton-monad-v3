// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/**
 * @title BurnButtonArenaV3
 * @notice Skill-based deterministic countdown & burn arena with auto-payouts,
 *         scheduled tournaments, and O(1) fallback vault.
 */
contract BurnButtonArenaV3 {
    address public constant BURN_ADDRESS = 0x000000000000000000000000000000000000dEaD;

    IERC20 public immutable token;
    address public immutable protocolTreasury;
    address public admin;

    struct RoundConfig {
        uint256 actionCost;
        uint256 timerBuffer;
        uint256 maxClicksPerWallet;
    }

    RoundConfig public currentConfig;
    RoundConfig public pendingConfig;
    bool public hasPendingConfig;

    uint256 public roundId;
    uint256 public deadline;
    uint256 public nextRoundStartTime;
    address public lastLeader;
    uint256 public mainPool;
    uint256 public upcomingPool;
    bool public isActive;
    bool public paused;

    mapping(uint256 => mapping(address => uint256)) public walletClicks;
    mapping(address => uint256) public fallbackVault;

    event ButtonPressed(
        uint256 indexed roundId,
        address indexed player,
        uint256 newDeadline,
        uint256 burnedAmount,
        uint256 mainPool
    );
    event RoundSettled(
        uint256 indexed roundId,
        address indexed winner,
        uint256 rewardAmount,
        bool autoPaid
    );
    event UpcomingPoolFunded(address indexed funder, uint256 amount, uint256 newUpcomingPool);
    event VaultClaimed(address indexed player, uint256 amount);
    event ConfigQueued(uint256 actionCost, uint256 timerBuffer, uint256 maxClicksPerWallet);
    event NextStartTimeUpdated(uint256 timestamp);
    event PausedStateChanged(bool isPaused);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Not arena admin");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "Arena is paused");
        _;
    }

    constructor(
        address _token,
        address _protocolTreasury,
        address _admin,
        uint256 _actionCost,
        uint256 _timerBuffer,
        uint256 _maxClicksPerWallet
    ) {
        require(_token != address(0) && _protocolTreasury != address(0) && _admin != address(0), "Zero address");
        require(_actionCost > 0 && _timerBuffer >= 10, "Invalid params");

        token = IERC20(_token);
        protocolTreasury = _protocolTreasury;
        admin = _admin;

        currentConfig = RoundConfig({
            actionCost: _actionCost,
            timerBuffer: _timerBuffer,
            maxClicksPerWallet: _maxClicksPerWallet
        });

        roundId = 1;
    }

    /**
     * @notice Press the button to reset the countdown timer and claim leadership.
     */
    function pressButton() external whenNotPaused {
        // 1. Settle expired active round automatically
        if (isActive && block.timestamp >= deadline) {
            _settleRound();
        }

        // 2. If starting a new round, enforce scheduled start time and apply queued config
        if (!isActive) {
            require(block.timestamp >= nextRoundStartTime, "Tournament not started yet");
            if (hasPendingConfig) {
                currentConfig = pendingConfig;
                hasPendingConfig = false;
            }
            if (upcomingPool > 0) {
                mainPool += upcomingPool;
                upcomingPool = 0;
            }
        }

        // 3. Anti-whale click limit check
        if (currentConfig.maxClicksPerWallet > 0) {
            require(
                walletClicks[roundId][msg.sender] < currentConfig.maxClicksPerWallet,
                "Max clicks per wallet reached"
            );
        }
        walletClicks[roundId][msg.sender] += 1;

        // 4. Tokenomics split: 45% Burn, 40% Active Pool, 10% Upcoming Pool, 5% Protocol
        uint256 cost = currentConfig.actionCost;
        uint256 burnShare = (cost * 45) / 100;
        uint256 poolShare = (cost * 40) / 100;
        uint256 upcomingShare = (cost * 10) / 100;
        uint256 protocolShare = cost - burnShare - poolShare - upcomingShare;

        require(token.transferFrom(msg.sender, BURN_ADDRESS, burnShare), "Burn transfer failed");
        require(token.transferFrom(msg.sender, protocolTreasury, protocolShare), "Protocol transfer failed");
        require(token.transferFrom(msg.sender, address(this), poolShare + upcomingShare), "Pool transfer failed");

        mainPool += poolShare;
        upcomingPool += upcomingShare;
        deadline = block.timestamp + currentConfig.timerBuffer;
        lastLeader = msg.sender;
        isActive = true;

        emit ButtonPressed(roundId, msg.sender, deadline, burnShare, mainPool);
    }

    /**
     * @notice Anyone can settle an expired round to trigger winner payout.
     */
    function settleExpiredRound() external {
        require(isActive && block.timestamp >= deadline, "Round still active");
        _settleRound();
    }

    /**
     * @notice Cleanly fund the upcoming round pool at any time without interfering with active matches.
     */
    function depositToUpcomingPool(uint256 amount) external {
        require(amount > 0, "Zero amount");
        require(token.transferFrom(msg.sender, address(this), amount), "Funding failed");
        upcomingPool += amount;
        emit UpcomingPoolFunded(msg.sender, amount, upcomingPool);
    }

    /**
     * @notice O(1) constant-gas fallback claim if direct auto-payout could not execute.
     */
    function claimFallbackVault() external {
        uint256 reward = fallbackVault[msg.sender];
        require(reward > 0, "Nothing to claim");
        fallbackVault[msg.sender] = 0;
        require(token.transfer(msg.sender, reward), "Claim transfer failed");
        emit VaultClaimed(msg.sender, reward);
    }

    function queueNextRoundConfig(
        uint256 _actionCost,
        uint256 _timerBuffer,
        uint256 _maxClicksPerWallet
    ) external onlyAdmin {
        require(_actionCost > 0 && _timerBuffer >= 10, "Invalid params");
        pendingConfig = RoundConfig(_actionCost, _timerBuffer, _maxClicksPerWallet);
        hasPendingConfig = true;
        emit ConfigQueued(_actionCost, _timerBuffer, _maxClicksPerWallet);
    }

    function setNextStartTime(uint256 _timestamp) external onlyAdmin {
        nextRoundStartTime = _timestamp;
        emit NextStartTimeUpdated(_timestamp);
    }

    function setPaused(bool _paused) external onlyAdmin {
        paused = _paused;
        emit PausedStateChanged(_paused);
    }

    function _settleRound() internal {
        address winner = lastLeader;
        uint256 reward = mainPool;
        uint256 settledId = roundId;

        mainPool = 0;
        isActive = false;
        roundId += 1;

        bool autoPaid = false;
        if (reward > 0 && winner != address(0)) {
            // Try direct auto-payout; fallback to O(1) vault on failure
            try token.transfer(winner, reward) returns (bool success) {
                if (success) {
                    autoPaid = true;
                } else {
                    fallbackVault[winner] += reward;
                }
            } catch {
                fallbackVault[winner] += reward;
            }
        }

        emit RoundSettled(settledId, winner, reward, autoPaid);
    }
}
