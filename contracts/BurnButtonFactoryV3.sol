// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./BurnButtonArenaV3.sol";

/**
 * @title BurnButtonFactoryV3
 * @notice Permissionless 1-click factory for deploying isolated BurnButton arenas.
 */
contract BurnButtonFactoryV3 {
    address public owner;
    address public protocolTreasury;

    address[] public allArenas;
    mapping(address => address[]) public arenasByToken;

    event ArenaDeployed(
        uint256 indexed arenaId,
        address indexed token,
        address indexed arenaAddress,
        address creator
    );

    modifier onlyOwner() {
        require(msg.sender == owner, "Not factory owner");
        _;
    }

    constructor(address _protocolTreasury) {
        require(_protocolTreasury != address(0), "Zero treasury");
        owner = msg.sender;
        protocolTreasury = _protocolTreasury;
    }

    /**
     * @notice Deploy a new custom burn arena for any ERC-20 token in one click.
     */
    function createArena(
        address _token,
        uint256 _actionCost,
        uint256 _timerBuffer,
        uint256 _maxClicksPerWallet
    ) external returns (address arenaAddress) {
        BurnButtonArenaV3 arena = new BurnButtonArenaV3(
            _token,
            protocolTreasury,
            msg.sender,
            _actionCost,
            _timerBuffer,
            _maxClicksPerWallet
        );

        arenaAddress = address(arena);
        uint256 arenaId = allArenas.length + 1;

        allArenas.push(arenaAddress);
        arenasByToken[_token].push(arenaAddress);

        emit ArenaDeployed(arenaId, _token, arenaAddress, msg.sender);
    }

    function getTotalArenas() external view returns (uint256) {
        return allArenas.length;
    }

    function getTokenArenas(address _token) external view returns (address[] memory) {
        return arenasByToken[_token];
    }

    function setProtocolTreasury(address _newTreasury) external onlyOwner {
        require(_newTreasury != address(0), "Zero treasury");
        protocolTreasury = _newTreasury;
    }
}
