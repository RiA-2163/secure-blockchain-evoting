// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract VoterIdentity is ERC721, Ownable {

    uint256 public nextTokenId;
    mapping(address => bool) public hasVoterID;

    constructor() ERC721("VoterIdentity", "VID") Ownable(msg.sender) {}

    // Admin verifies voter and gives ID
    function issueVoterID(address voter) external onlyOwner {
        require(!hasVoterID[voter], "Already registered");

        uint256 tokenId = nextTokenId;
        nextTokenId++;

        _safeMint(voter, tokenId);
        hasVoterID[voter] = true;
    }

    // --------- SOULBOUND PART (IMPORTANT) ----------
    // Block ALL transfers after mint
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override returns (address) {

        address from = _ownerOf(tokenId);

        // allow minting (from == 0)
        if (from != address(0) && to != address(0)) {
            revert("Voter ID is non-transferable");
        }

        return super._update(to, tokenId, auth);
    }
}

