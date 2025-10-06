// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

library VestingMath {
    function linearVested(uint256 total, uint64 start, uint64 duration, uint64 t) internal pure returns (uint256) {
        if (t <= start) return 0;
        if (t >= start + duration) return total;
        uint256 elapsed = uint256(t - start);
        return (total * elapsed) / uint256(duration);
    }
}


