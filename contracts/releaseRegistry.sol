// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract ReleaseRegistry {
    struct Project {
        uint256 threshold;                 // approvals needed
        mapping(address => bool) isMaintainer;
        bool exists;
    }

    mapping(bytes32 => Project) public projects;

    function createProject(bytes32 id, address[] calldata maintainers, uint256 threshold) external {
        require(!projects[id].exists, "Project exists");
        require(threshold >= 2, "Need at least 2");

        Project storage p = projects[id];
        for (uint256 i = 0; i < maintainers.length; i++) {
            require(!p.isMaintainer[maintainers[i]], "Duplicate maintainer");
            p.isMaintainer[maintainers[i]] = true;
        }
        require(threshold <= maintainers.length, "Threshold too high");

        p.threshold = threshold;
        p.exists = true;
    }
}