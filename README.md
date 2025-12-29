# ZK Rollup Bridge & Submitter

This repository contains the full stack for an L1 ZK Rollup Bridge, consisting of Solidity smart contracts and a Rust-based Batch Submitter service.

## Components

### 1. Contracts (`contracts/`)
*   **Technology:** Solidity, Hardhat, TypeScript.
*   **Role:** The L1 settlement layer. It verifies ZK proofs, stores the state root, and manages Data Availability (DA) commitments (Calldata or Blobs).
*   **Key Files:** `ZKRollupBridge.sol`, `BlobDA.sol`, `MockVerifier.sol`.

### 2. Submitter (`submitter/`)
*   **Technology:** Rust, Tokio, Ethers-rs, SQLx.
*   **Role:** The off-chain service that watches for new batches, generates proofs (via a Prover), and submits state transitions to the L1 Bridge.
*   **Architecture:** Hexagonal (Ports & Adapters), DDD.

## Sync Strategy & Workflows

This "Core" repository acts as a monolithic workspace for integration. The components are managed via **Git Submodules** pointing to their respective repositories.

*   **Setup:** `make setup`
*   **Sync:** `make pull` (Update submodules)
*   **Status:** `make status`

👉 **See [SYNC_STRATEGY.md](SYNC_STRATEGY.md) for the full Multi-Repo Guide.**

## Local Testing

We have established a robust local testing pipeline to simulate the end-to-end flow using a local Hardhat node.

**Quick Summary:**
1.  **Start Hardhat:** `npx hardhat node` (in `contracts/`).
2.  **Deploy:** `npx hardhat run scripts/deploy-test-net.ts` (deploys Bridge + Mock Blobs).
3.  **Simulate:** `npx hardhat run scripts/generate-mock-batch.ts` (creates config & mock data).
4.  **Run Submitter:** `cargo run` (with generated config).
5.  **Verify:** `npx hardhat run scripts/verify-state.ts`.

👉 **See [LOCAL_TESTING.md](LOCAL_TESTING.md) for full instructions.**

## Development

*   **Contracts:** See `contracts/README.md`.
*   **Submitter:** See `submitter/README.md`.
