# Foundry Raffle

A decentralized raffle (lottery) smart contract built with Solidity and Foundry.
Players enter by paying an ETH fee, and a winner is automatically picked using Chainlink VRF for randomness and Chainlink Automation to trigger the draw.

---

## Requirements

- [Git](https://git-scm.com/)
- [Foundry](https://getfoundry.sh/)
  ```bash
  curl -L https://foundry.paradigm.xyz | bash
  foundryup
  ```
- A wallet with Sepolia ETH and LINK for testnet deployment
  - Sepolia ETH → [faucets.alchemy.com](https://faucets.alchemy.com/)
  - LINK → [faucets.chain.link](https://faucets.chain.link/)

---

## Installation

```bash
git clone https://github.com/YOUR_USERNAME/foundry-raffle
cd foundry-raffle
forge install
forge build
```

---

## Environment Variables

Create a `.env` file in the project root:

```env
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_KEY
PRIVATE_KEY=0xYOUR_PRIVATE_KEY
ETHERSCAN_API_KEY=YOUR_ETHERSCAN_KEY
```

> Never commit your `.env` file. Add it to `.gitignore`.

Then load it:

```bash
source .env
```

---

## Usage

### Run Tests

```bash
# Run all tests
forge test

# Run with full traces (useful for debugging)
forge test -vvvv

# Run a specific test
forge test --match-test testFunctionName -vvvv

# Run against a forked network
forge test --fork-url $SEPOLIA_RPC_URL
```

### Deploy Locally

```bash
# Start local blockchain
anvil

# Deploy in a new terminal
forge script script/DeployRaffle.s.sol --rpc-url http://localhost:8545 --private-key $PRIVATE_KEY --broadcast
```

### Deploy to Sepolia

```bash
forge script script/DeployRaffle.s.sol \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

### VRF Subscription Scripts

```bash
# Create subscription
forge script script/Interactions.s.sol:CreateSubscription --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY --broadcast

# Fund subscription
forge script script/Interactions.s.sol:FundSubscription --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY --broadcast

# Add raffle as consumer
forge script script/Interactions.s.sol:AddConsumer --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY --broadcast
```

---

## How It Works

1. Players call `enterRaffle()` and pay the entrance fee in ETH
2. After the time interval passes, Chainlink Automation calls `checkUpkeep()`
3. If conditions are met, `performUpkeep()` is triggered and requests a random number from Chainlink VRF
4. VRF returns the random number, a winner is picked from the players array, and the contract balance is sent to them
5. The raffle resets automatically for the next round

---

## Project Structure

```
foundry-raffle/
├── src/
│   └── Raffle.sol
├── script/
│   ├── DeployRaffle.s.sol
│   ├── HelperConfig.s.sol
│   └── Interactions.s.sol
├── test/
│   ├── unit/
│   │   └── RaffleTest.t.sol
│   └── integration/
│       └── InteractionsTest.t.sol
├── lib/
├── .env               # your secrets (gitignored)
├── .env.example       # template — safe to commit
├── foundry.toml
└── README.md
```

---

## Contract Details

| Parameter | Value |
|-----------|-------|
| Entrance Fee | 0.01 ETH |
| Draw Interval | 30 seconds |
| Randomness | Chainlink VRF V2.5 |
| Automation | Chainlink Automation |
| Sepolia VRF Coordinator | `0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B` |

---

## Acknowledgements

- [Cyfrin Updraft](https://updraft.cyfrin.io/) — Foundry Smart Contract course
- [Chainlink Docs](https://docs.chain.link/)
- [Foundry Book](https://book.getfoundry.sh/)
