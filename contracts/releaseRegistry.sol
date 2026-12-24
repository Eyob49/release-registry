// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract ReleaseRegistry {
    struct Project {
        uint256 threshold;
        mapping(address => bool) isMaintainer;
        bool exists;
    }

    struct Release {
        bytes32 fileHash;
        uint256 approvals;
        bool revoked;
        mapping(address => bool) approvedBy;
    }

    mapping(bytes32 => Project) public projects;
    mapping(bytes32 => mapping(string => Release)) public releases;
    mapping(bytes32 => mapping(bytes32 => string)) public hashToVersion;

    event ProjectCreated(bytes32 indexed id, address creator, uint256 threshold);
    event ReleaseProposed(bytes32 indexed id, string version, bytes32 fileHash, address by);
    event ReleaseApproved(bytes32 indexed id, string version, address by);
    event ReleaseRevoked(bytes32 indexed id, string version, address by);

    function createProject(bytes32 name, address[] calldata maintainers, uint256 threshold)
        external
        returns (bytes32 id)
    {
        id = keccak256(abi.encode(msg.sender, name));
        require(!projects[id].exists, "Project exists");
        require(threshold >= 2, "Need at least 2");

        Project storage p = projects[id];
        for (uint256 i = 0; i < maintainers.length; i++) {
            require(maintainers[i] != address(0), "Zero address");
            require(!p.isMaintainer[maintainers[i]], "Duplicate maintainer");
            p.isMaintainer[maintainers[i]] = true;
        }
        require(threshold <= maintainers.length, "Threshold too high");

        p.threshold = threshold;
        p.exists = true;
        emit ProjectCreated(id, msg.sender, threshold);
    }

    function proposeRelease(bytes32 id, string calldata version, bytes32 fileHash) external {
        require(projects[id].isMaintainer[msg.sender], "Not a maintainer");
        require(fileHash != bytes32(0), "Empty hash");
        require(bytes(version).length > 0, "Empty version");
        require(bytes(hashToVersion[id][fileHash]).length == 0, "Hash already used");

        Release storage r = releases[id][version];
        require(r.fileHash == bytes32(0), "Version exists");

        r.fileHash = fileHash;
        r.approvals = 1;
        r.approvedBy[msg.sender] = true;
        hashToVersion[id][fileHash] = version;
        emit ReleaseProposed(id, version, fileHash, msg.sender);
    }

    function approveRelease(bytes32 id, string calldata version, bytes32 fileHash) external {
        require(projects[id].isMaintainer[msg.sender], "Not a maintainer");

        Release storage r = releases[id][version];
        require(r.fileHash != bytes32(0), "Release not found");
        require(!r.revoked, "Release revoked");
        require(r.fileHash == fileHash, "Hash mismatch");
        require(!r.approvedBy[msg.sender], "Already approved");

        r.approvedBy[msg.sender] = true;
        r.approvals += 1;
        emit ReleaseApproved(id, version, msg.sender);
    }

    function revokeRelease(bytes32 id, string calldata version) external {
        require(projects[id].isMaintainer[msg.sender], "Not a maintainer");

        Release storage r = releases[id][version];
        require(r.fileHash != bytes32(0), "Release not found");
        require(!r.revoked, "Already revoked");

        r.revoked = true;
        emit ReleaseRevoked(id, version, msg.sender);
    }

    function getRelease(bytes32 id, string memory version)
        public
        view
        returns (bytes32 fileHash, uint256 approvals, uint256 threshold, bool approved, bool revoked)
    {
        Release storage r = releases[id][version];
        fileHash = r.fileHash;
        approvals = r.approvals;
        revoked = r.revoked;
        threshold = projects[id].threshold;
        approved = fileHash != bytes32(0) && !revoked && approvals >= threshold;
    }
}