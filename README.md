# 🔴 BurnButton Factory v3.0 (Monad / EVM)

**BurnButton Factory v3.0** is a permissionless, non-custodial **Burn-as-a-Service (BaaS)** and skill-based on-chain countdown protocol engineered for **Monad's parallel EVM**.

Inspired by Reddit's legendary social psychology experiment (*The Button*), BurnButton transforms token deflation into a viral, high-retention multiplayer coordination game with zero RNG/gambling mechanics.

## 🚀 What's New in v3.0
* **1-Click Permissionless Factory (`BurnButtonFactory.sol`):** Any token or project can deploy multiple isolated, custom-configured burn arenas (e.g., Micro-Stakes, High-Roller, Blitz) in one transaction.
* **Auto-Payout with O(1) Fallback:** Rewards are automatically transferred to the round winner upon settlement, with a gas-constant O(1) fallback vault eliminating historical loop bottlenecks.
* **Smart Upcoming Pool (`upcomingPool`):** Zero confusion for tournament managers—deposits always seed the next round cleanly without interfering with live matches.
* **Scheduled Tournaments & Queued Configs:** Admins can schedule exact start times and queue parameter updates (click cost, timer buffer, anti-whale limits) to apply seamlessly between rounds.

## 🔥 Tokenomics (45 / 40 / 10 / 5)
Every button press executes 3 atomic on-chain transfers:
* **45% Permanently Burned:** Sent to `0xdead`, shrinking circulating supply.
* **40% Active Winner Pool:** Claimed by the absolute last strategist to click.
* **10% Upcoming Round Seed:** Automatically bootstraps the next match.
* **5% Protocol Revenue:** Routed to multi-chain `$BBTN` buyback-and-burn & staker rewards.

## 🌐 Live Mainnet Proof-of-Work
Battle-tested v2.0 deployment: [burnbutton.xyz](https://burnbutton.xyz)

## 🧪 Monad Testnet Deployment (v3.0)
* **Network:** Monad Testnet (Chain ID: `10143`)
* **BurnButtonFactoryV3:** [`0x9CF22fBE1d65bBc97cADfeaA1e97a7451B1ccEeC`](https://testnet.monadvision.com/address/0x9CF22fBE1d65bBc97cADfeaA1e97a7451B1ccEeC)
