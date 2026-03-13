// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/*
 * Interface for Zero-Knowledge Proof verifier
 * (zk-SNARK / zk-STARK verifier generated off-chain)
 */
 interface IVoterIdentity {
    function hasVoterID(address user) external view returns (bool);
}

interface IZKVerifier {
    function verifyProof(
        bytes calldata proof,
        uint256 candidateIndex
    ) external view returns (bool);
}

contract SecureVoting is Ownable, ReentrancyGuard {

    // Election states
    enum ElectionState { NotStarted, Active, Runoff, Ended }

    struct Candidate {
        string name;
        uint256 voteCount;
    }

    // State variables
    ElectionState public state;
    uint256 public startTime;
    uint256 public immutable electionDuration;
    string public electionName;
    uint256 public totalVotes;

    Candidate[] public candidates;
    mapping(address => bool) public hasVoted;

    // Runoff-related variables
    uint256[] public runoffCandidates;
    mapping(address => bool) public hasVotedRunoff;
    mapping(uint256 => uint256) public runoffVotes;
    
    // VoterIdentity verifier contract
    IVoterIdentity public voterIdentity;

    // Zero-Knowledge verifier contract
    IZKVerifier public zkVerifier;

    // Events
    event ElectionStarted(uint256 startTime);
    event VoteSubmitted(address indexed voter, uint256 candidateIndex, uint256 timestamp);
    event ElectionEnded(uint256 totalVotes);
    event WinnerDeclared(string[] winners, uint256 voteCount);

    // Modifiers
    modifier onlyActive() {
        require(state == ElectionState.Active, "Election not active");
        _;
    }

    modifier onlyNotStarted() {
        require(state == ElectionState.NotStarted, "Election already started or ended");
        _;
    }

    /*
     * Constructor
     * _zkVerifier can be address(0) if ZKP is not deployed yet
     */
    constructor(
        address _identityAddress,
        string memory _name,
        uint256 _duration,
        string[] memory _candidates,
        address _zkVerifier
    ) Ownable(msg.sender) {
        // connect identity contract
        voterIdentity = IVoterIdentity(_identityAddress);
        require(_duration > 0, "Duration must be > 0");
        require(_candidates.length >= 2, "At least 2 candidates required");

        electionName = _name;
        electionDuration = _duration;
        zkVerifier = IZKVerifier(_zkVerifier);
        state = ElectionState.NotStarted;

        for (uint256 i = 0; i < _candidates.length; i++) {
            candidates.push(
                Candidate({ name: _candidates[i], voteCount: 0 })
            );
        }
    }

    // ---------------- ELECTION LIFECYCLE ----------------

    function startElection() external onlyOwner onlyNotStarted {
        startTime = block.timestamp;
        state = ElectionState.Active;
        emit ElectionStarted(startTime);
    }

    // ---------------- NORMAL VOTING ----------------

    function vote(uint256 _index) external onlyActive nonReentrant {
        require(voterIdentity.hasVoterID(msg.sender), "Not a verified voter");
        require(block.timestamp < startTime + electionDuration, "Election ended");
        require(_index < candidates.length, "Invalid candidate");
        require(!hasVoted[msg.sender], "Already voted");

        candidates[_index].voteCount++;
        totalVotes++;
        hasVoted[msg.sender] = true;

        emit VoteSubmitted(msg.sender, _index, block.timestamp);
    }

    // ---------------- ZKP-BASED VOTING ----------------

    /*
     * Anonymous voting using Zero-Knowledge Proof
     * Proof is generated off-chain (Circom / SnarkJS)
     */
    function voteWithZKP(
        uint256 _candidateIndex,
        bytes calldata _proof
    ) external onlyActive nonReentrant {

        require(block.timestamp < startTime + electionDuration, "Election ended");
        require(_candidateIndex < candidates.length, "Invalid candidate");
        require(!hasVoted[msg.sender], "Already voted");
        require(address(zkVerifier) != address(0), "ZK verifier not set");

        require(
            zkVerifier.verifyProof(_proof, _candidateIndex),
            "Invalid zero-knowledge proof"
        );

        candidates[_candidateIndex].voteCount++;
        totalVotes++;
        hasVoted[msg.sender] = true;

        emit VoteSubmitted(msg.sender, _candidateIndex, block.timestamp);
    }

    // ---------------- SCALABILITY SUPPORT ----------------

    /*
     * Batch vote aggregation (Layer-2 / Rollup ready)
     * Votes can be collected off-chain and settled on-chain
     */
    function batchCountVotes(uint256[] calldata _candidateIndices)
        external
        onlyOwner
    {
        for (uint256 i = 0; i < _candidateIndices.length; i++) {
            require(_candidateIndices[i] < candidates.length, "Invalid candidate");
            candidates[_candidateIndices[i]].voteCount++;
            totalVotes++;
        }
    }

    // ---------------- END ELECTION ----------------

    function endElection() external onlyOwner onlyActive {
        require(block.timestamp >= startTime + electionDuration, "Duration not elapsed");
        emit ElectionEnded(totalVotes);
        _declareWinner();
    }

    function _declareWinner() internal {
        uint256 maxVotes = 0;
        uint256 winnerCount = 0;

        for (uint256 i = 0; i < candidates.length; i++) {
            if (candidates[i].voteCount > maxVotes) {
                maxVotes = candidates[i].voteCount;
                winnerCount = 1;
            } else if (candidates[i].voteCount == maxVotes) {
                winnerCount++;
            }
        }

        // Tie → Runoff
        if (winnerCount > 1) {
            for (uint256 i = 0; i < candidates.length; i++) {
                if (candidates[i].voteCount == maxVotes) {
                    runoffCandidates.push(i);
                }
            }
            state = ElectionState.Runoff;
        }
        // Single winner
        else {
            string[] memory winners = new string[](1);

            for (uint256 i = 0; i < candidates.length; i++) {
                if (candidates[i].voteCount == maxVotes) {
                    winners[0] = candidates[i].name;
                    break;
                }
            }

            state = ElectionState.Ended;
            emit WinnerDeclared(winners, maxVotes);
        }
    }

    // ---------------- RUNOFF VOTING ----------------

    function voteRunoff(uint256 _candidateIndex) external {
        require(state == ElectionState.Runoff, "Runoff not active");
        require(voterIdentity.hasVoterID(msg.sender), "Not a verified voter");
        require(!hasVotedRunoff[msg.sender], "Already voted in runoff");

        bool valid;
        for (uint256 i = 0; i < runoffCandidates.length; i++) {
            if (runoffCandidates[i] == _candidateIndex) {
                valid = true;
                break;
            }
        }
        require(valid, "Candidate not in runoff");

        runoffVotes[_candidateIndex]++;
        hasVotedRunoff[msg.sender] = true;
    }

    function endRunoff() external onlyOwner {
        require(state == ElectionState.Runoff, "Runoff not active");

        uint256 maxVotes = 0;
        uint256 winner;

        for (uint256 i = 0; i < runoffCandidates.length; i++) {
            uint256 idx = runoffCandidates[i];
            if (runoffVotes[idx] > maxVotes) {
                maxVotes = runoffVotes[idx];
                winner = idx;
            }
        }

        string[] memory winners = new string[](1);
        winners[0] = candidates[winner].name;

        state = ElectionState.Ended;
        emit WinnerDeclared(winners, maxVotes);
    }

    // ---------------- VIEW FUNCTIONS ----------------

    function getCandidatesCount() external view returns (uint256) {
        return candidates.length;
    }

    function getWinner() external view returns (string[] memory, uint256) {
    require(state == ElectionState.Ended, "Election not ended");

    uint256 maxVotes = 0;
    uint256 count = 0;

    // If runoff happened
    if(runoffCandidates.length > 0){

        for(uint256 i = 0; i < runoffCandidates.length; i++){

            uint256 candidateIndex = runoffCandidates[i];

            if(runoffVotes[candidateIndex] > maxVotes){
                maxVotes = runoffVotes[candidateIndex];
                count = 1;
            }
            else if(runoffVotes[candidateIndex] == maxVotes){
                count++;
            }
        }

        string[] memory runoffWinners = new string[](count);
        uint256 w;

        for(uint256 i = 0; i < runoffCandidates.length; i++){

            uint256 candidateIndex = runoffCandidates[i];

            if(runoffVotes[candidateIndex] == maxVotes){
                runoffWinners[w++] = candidates[candidateIndex].name;
            }
        }

        return (runoffWinners, maxVotes);
    }

    // If no runoff happened
    for(uint256 i = 0; i < candidates.length; i++){

        if(candidates[i].voteCount > maxVotes){
            maxVotes = candidates[i].voteCount;
            count = 1;
        }
        else if(candidates[i].voteCount == maxVotes){
            count++;
        }
    }

    string[] memory winners = new string[](count);
    uint256 idx;

    for(uint256 i = 0; i < candidates.length; i++){

        if(candidates[i].voteCount == maxVotes){
            winners[idx++] = candidates[i].name;
        }
    }

    return (winners, maxVotes);

}
/*
 * NOTE:
 * - Zero-knowledge proofs are generated off-chain.
 * - This contract is Layer-2 compatible (Polygon / Optimism / Arbitrum).
 * - Batch voting simulates rollup-based scalability.
 */
}