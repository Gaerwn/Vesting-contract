// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

interface ITeamVesting {
    struct Schedule {
        address beneficiary;
        IERC20 token;
        uint64 start;
        uint64 cliffDuration;
        uint64 duration;
        uint256 totalAmount;
        uint256 claimedAmount;
        bool revocable;
        bool revoked;
        uint64 revokeTimestamp;
    }

    event ScheduleCreated(uint256 indexed scheduleId, address indexed beneficiary, address indexed token, uint256 totalAmount, uint64 start, uint64 cliffDuration, uint64 duration, bool revocable);
    event Claimed(uint256 indexed scheduleId, address indexed beneficiary, address indexed token, uint256 amount);
    event Revoked(uint256 indexed scheduleId, address indexed beneficiary, address indexed token, uint256 unvestedReturned, uint64 revokeTimestamp);

    function createSchedule(
        address beneficiary,
        IERC20 token,
        uint64 start,
        uint64 cliffDuration,
        uint64 duration,
        uint256 totalAmount,
        bool revocable
    ) external returns (uint256 scheduleId);

    function claim(uint256 scheduleId) external returns (uint256 claimedAmount);

    function revoke(uint256 scheduleId) external;

    function vestedAmount(uint256 scheduleId, uint64 timestamp) external view returns (uint256);

    function releasableAmount(uint256 scheduleId) external view returns (uint256);

    function getSchedule(uint256 scheduleId) external view returns (Schedule memory);
}


