# Local Testing Instructions

This document explains how to verify the Smart Contract integration using the Rust Submitter and local Hardhat node.

## 1. Prerequisites

Ensure dependencies are installed and the environment is compiled:

### Contracts
```bash
cd contracts
npm ci
npx hardhat compile
cd ..
```

### Rust Submitter
Ensure Rust is installed (cargo).
```bash
cd submitter
# Build to ensure dependencies are ready
cargo build
cd ..
```

## 2. Setting up the Local Testnet

We use a local Hardhat node to simulate the L1 network. We also run a specific deployment script that includes `TestBlobDA` to mock EIP-4844 blobs (since Hardhat local nodes do not fully support blob transactions yet).

1.  **Start Hardhat Node:**
    Open a terminal and run:
    ```bash
    cd contracts
    npx hardhat node
    ```
    *Keep this terminal running.*

2.  **Deploy Contracts:**
    Open a **new terminal** and run:
    ```bash
    cd contracts
    npx hardhat run scripts/deploy-test-net.ts --network localhost
    ```
    *   This script deploys `ZKRollupBridge`, `MockVerifier`, `CalldataDA`, `BlobDA`, and `TestBlobDA`.
    *   It saves the deployment addresses to `contracts/deployments.json`.

## 3. Simulating the Pipeline

We simulate the "Phase 1: Mock Executor" by generating valid batch data and creating a configuration file for the Submitter.

1.  **Generate Mock Batch:**
    In the same terminal (contracts folder):
    ```bash
    npx hardhat run scripts/generate-mock-batch.ts --network localhost
    ```
    *   Generates a batch with a random State Root and Blob Hash.
    *   **Crucially**, it registers the Blob Hash in the `TestBlobDA` contract. This pre-authorization allows the Bridge to accept the mock blob hash during the `commitBatch` transaction.
    *   Creates `submitter/local_test.yaml` (configuration) and `submitter/test_data.txt` (batch data).

## 4. Running the Submitter

Now we run the actual Rust Submitter service against the local contracts.

1.  **Prepare Environment:**
    ```bash
    cd ../submitter

    # Create data directory for SQLite
    mkdir -p data
    touch data/submitter.db

    # Export required Environment Variables
    export DATABASE_URL=sqlite://data/submitter.db

    # This key matches Hardhat Account #19 (pre-funded)
    export SUBMITTER_PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80

    # Optional: Enable debug logs
    export RUST_LOG=debug
    ```

    *Note: If you have run this before, you may want to delete `data/submitter.db` to start fresh.*

2.  **Run Submitter:**
    ```bash
    cargo run --bin submitter -- --config local_test.yaml
    ```

3.  **Observe Logs:**
    You should see the Submitter:
    *   `Discovered`: Pick up the batch from the config/seed.
    *   `Proving`: Generate a proof (Mock Prover returns a valid dummy proof).
    *   `Proved`: Transition status.
    *   `Submitting`: Send the transaction to Hardhat.
    *   `Submitted`: Transaction hash generated.
    *   Wait for confirmation (check Hardhat node logs to see the block mined).

## 5. Verification

Verify that the Bridge contract has actually updated its state on-chain.

1.  **Run Verification Script:**
    ```bash
    cd ../contracts
    npx hardhat run scripts/verify-state.ts --network localhost
    ```

2.  **Expected Output:**
    ```text
    Verifying On-Chain State...
    Current State:
     - Next Batch ID: 2
     - State Root: 0x... (matches generated root)
    ✅ SUCCESS: State Root matches expected value.
    ```

## Troubleshooting

*   **"Address already in use"**: The Submitter tries to bind port 9000 for metrics. If it fails, ensure no other instance is running (`killall submitter`).
*   **"Invalid proof format"**: Ensure you are using the latest code where `prover_mock.rs` generates a 512-character hex string (256 bytes).
*   **Database locks**: If using SQLite and the process crashes, delete `data/submitter.db` to reset.
