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

    struct Release {
    bytes32 fileHash;
    uint256 approvals;
    mapping(address => bool) approvedBy;
}

mapping(bytes32 => mapping(string => Release)) public releases;

function proposeRelease(bytes32 id, string calldata version, bytes32 fileHash) external {
    require(projects[id].isMaintainer[msg.sender], "Not a maintainer");
    require(fileHash != bytes32(0), "Empty hash");

    Release storage r = releases[id][version];
    require(r.fileHash == bytes32(0), "Version exists");

    r.fileHash = fileHash;
    r.approvals = 1;
    r.approvedBy[msg.sender] = true;
}

function approveRelease(bytes32 id, string calldata version, bytes32 fileHash) external {
    require(projects[id].isMaintainer[msg.sender], "Not a maintainer");

    Release storage r = releases[id][version];
    require(r.fileHash != bytes32(0), "Release not found");
    require(r.fileHash == fileHash, "Hash mismatch");
    require(!r.approvedBy[msg.sender], "Already approved");

    r.approvedBy[msg.sender] = true;
    r.approvals += 1;
}

function getRelease(bytes32 id, string calldata version)
    external
    view
    returns (bytes32 fileHash, uint256 approvals, uint256 threshold, bool approved)
{
    Release storage r = releases[id][version];
    fileHash = r.fileHash;
    approvals = r.approvals;
    threshold = projects[id].threshold;
    approved = fileHash != bytes32(0) && approvals >= threshold;
}
}