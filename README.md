# 🗳 Secure Blockchain Voting DApp

A decentralized voting system built using Ethereum smart contracts that ensures secure, transparent, and tamper-proof elections.

This project implements voter identity verification using NFT-based identities and includes an automatic runoff election mechanism in case of tie results.

---

# 🚀 Features

* ✅ Decentralized voting using Ethereum
* ✅ NFT-based voter identity verification
* ✅ One voter → one vote enforcement
* ✅ Election lifecycle management
* ✅ Automatic runoff election for tie resolution
* ✅ Transparent vote counting
* ✅ Web3 frontend integration using Ethers.js
* ✅ MetaMask wallet connectivity

---

# 🏗 Architecture

Frontend → Web3 → Smart Contracts → Ethereum Network

Components:

* **VoterIdentity.sol**

  * Issues non-transferable NFT voter IDs
  * Ensures verified voters only

* **SecureVoting.sol**

  * Manages election lifecycle
  * Handles voting logic
  * Detects tie situations
  * Runs runoff election
  * Declares final winner

---

# ⚙️ Technologies Used

* Solidity
* Ethereum Blockchain
* Remix IDE
* MetaMask
* Ethers.js
* HTML / JavaScript

---

# 🧠 Election Workflow

1️⃣ Admin deploys smart contracts
2️⃣ Admin issues voter identity NFTs
3️⃣ Election is started
4️⃣ Verified voters cast votes
5️⃣ Smart contract records votes immutably
6️⃣ If tie occurs → runoff election triggered
7️⃣ Runoff voting decides final winner

---

# 🖥 Screenshots

### Voting Interface

<img width="629" height="339" alt="VotingInterFF" src="https://github.com/user-attachments/assets/18cc014f-abbd-46a9-bc68-a38f4693139e" />

### Runoff Election

<img width="987" height="623" alt="Screenshot (663)" src="https://github.com/user-attachments/assets/32ef538f-b6b8-4870-845e-4d3fbc392469" />

### Winner Result

<img width="665" height="360" alt="Screenshot 2026-03-13 192532" src="https://github.com/user-attachments/assets/d40f9ab7-cc9e-42eb-9a97-b93a0b4468b4" />

---

# 📊 Example Voting Scenario

| Candidate | Votes |
| --------- | ----- |
| Alice     | 2     |
| Bob       | 2     |
| Charlie   | 1     |

Tie detected → Runoff between **Alice and Bob**

| Candidate | Runoff Votes |
| --------- | ------------ |
| Alice     | 2            |
| Bob       | 1            |

🏆 **Winner: Alice**

---

# 🔐 Security Features

* NFT-based voter verification
* Smart contract immutability
* Prevention of double voting
* Transparent vote counting
* Blockchain-based auditability

---

# 📚 Research Contribution

This project demonstrates how blockchain technology can be used to build a secure and transparent electronic voting system with automated runoff election mechanisms.

---

# 👨‍💻 Author

Subhashree Mallia

---

# 📄 License

MIT License
