// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {SafeERC20, IERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ITeamVesting} from "../interfaces/ITeamVesting.sol";
import {VestingMath} from "../libraries/VestingMath.sol";

contract TeamVesting is ITeamVesting, Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    uint256 private _nextScheduleId;
    mapping(uint256 => Schedule) private _schedules;
    mapping(address => uint256[]) private _beneficiaryToSchedules;

    constructor(address initialOwner) Ownable(initialOwner) {}

    function createSchedule(
        address beneficiary,
        IERC20 token,
        uint64 start,
        uint64 cliffDuration,
        uint64 duration,
        uint256 totalAmount,
        bool revocable
    ) external override onlyOwner returns (uint256 scheduleId) {
        require(beneficiary != address(0), "beneficiary=0");
        require(address(token) != address(0), "token=0");
        require(duration > 0, "duration=0");
        require(totalAmount > 0, "amount=0");
        require(cliffDuration <= duration, "cliff>duration");

        scheduleId = ++_nextScheduleId;
        _schedules[scheduleId] = Schedule({
            beneficiary: beneficiary,
            token: token,
            start: start,
            cliffDuration: cliffDuration,
            duration: duration,
            totalAmount: totalAmount,
            claimedAmount: 0,
            revocable: revocable,
            revoked: false,
            revokeTimestamp: 0
        });
        _beneficiaryToSchedules[beneficiary].push(scheduleId);

        // Контракт должен уже иметь достаточный баланс токенов
        require(token.balanceOf(address(this)) >= totalAmount + _totalReserved(token), "insufficient contract balance");

        emit ScheduleCreated(scheduleId, beneficiary, address(token), totalAmount, start, cliffDuration, duration, revocable);
    }

    function claim(uint256 scheduleId) external override nonReentrant returns (uint256 claimedAmount_) {
        Schedule storage s = _schedules[scheduleId];
        require(s.beneficiary != address(0), "not found");
        require(msg.sender == s.beneficiary, "only beneficiary");

        uint256 releasable = releasableAmount(scheduleId);
        require(releasable > 0, "nothing to claim");

        s.claimedAmount += releasable;
        s.token.safeTransfer(s.beneficiary, releasable);
        emit Claimed(scheduleId, s.beneficiary, address(s.token), releasable);
        return releasable;
    }

    function revoke(uint256 scheduleId) external override onlyOwner {
        Schedule storage s = _schedules[scheduleId];
        require(s.beneficiary != address(0), "not found");
        require(s.revocable, "not revocable");
        require(!s.revoked, "already revoked");

        s.revoked = true;
        s.revokeTimestamp = uint64(block.timestamp);

        uint256 vested = _vestedAtSchedule(s, s.revokeTimestamp);
        uint256 unvested = s.totalAmount - vested;
        if (unvested > 0) {
            s.token.safeTransfer(owner(), unvested);
        }
        emit Revoked(scheduleId, s.beneficiary, address(s.token), unvested, s.revokeTimestamp);
    }

    function vestedAmount(uint256 scheduleId, uint64 timestamp) public view override returns (uint256) {
        Schedule storage s = _schedules[scheduleId];
        require(s.beneficiary != address(0), "not found");
        return _vestedAtSchedule(s, timestamp);
    }

    function releasableAmount(uint256 scheduleId) public view override returns (uint256) {
        Schedule storage s = _schedules[scheduleId];
        require(s.beneficiary != address(0), "not found");
        uint64 t = uint64(block.timestamp);
        if (s.revoked && s.revokeTimestamp < t) {
            t = s.revokeTimestamp;
        }
        uint256 vested = _vestedAtSchedule(s, t);
        return vested > s.claimedAmount ? vested - s.claimedAmount : 0;
    }

    function getSchedule(uint256 scheduleId) external view override returns (Schedule memory) {
        return _schedules[scheduleId];
    }

    function _vestedAtSchedule(Schedule storage s, uint64 t) internal view returns (uint256) {
        if (t < s.start + s.cliffDuration) {
            return 0;
        }
        return VestingMath.linearVested(s.totalAmount, s.start, s.duration, t);
    }

    function _totalReserved(IERC20 token) internal view returns (uint256) {
        uint256 reserved;
        for (uint256 id = 1; id <= _nextScheduleId; id++) {
            Schedule storage s = _schedules[id];
            if (address(s.token) != address(token)) continue;
            uint256 remaining = s.totalAmount - s.claimedAmount;
            // Если уже был revoke, то оставшиеся после возврата средства не зарезервированы
            if (s.revoked) {
                uint256 vestedAtRevoke = _vestedAtSchedule(s, s.revokeTimestamp);
                if (remaining > (s.totalAmount - vestedAtRevoke)) {
                    remaining = s.totalAmount - vestedAtRevoke - s.claimedAmount;
                } else {
                    remaining = vestedAtRevoke > s.claimedAmount ? vestedAtRevoke - s.claimedAmount : 0;
                }
            }
            reserved += remaining;
        }
        return reserved;
    }
}


