# Docker Simulation Guide

This guide explains how to run the full simulation using Docker Compose. This provides a more realistic environment with a Postgres database, a mock Executor service, and the Rust Submitter interacting with a local L1 node.

## Architecture

*   **`l1-node`**: A Hardhat node acting as the L1 Ethereum chain.
*   **`postgres`**: The database used by the Submitter and Executor.
*   **`executor-mock`**: A Python script simulating the L2 Executor. It periodically generates batches and inserts them into Postgres.
*   **`submitter`**: The Rust service that reads batches from Postgres, generates proofs, and submits them to `l1-node`.
*   **`setup`**: A one-off container that deploys the smart contracts to `l1-node`.

## Input Data API

### Executor Output (Submitter Input)

The Submitter reads batches from the `batches` table in Postgres. The Executor is expected to populate this table.

**Schema:**

| Column | Type | Description |
| :--- | :--- | :--- |
| `id` | `TEXT` (UUID) | Unique Batch ID. |
| `data_file` | `TEXT` | Path to batch data file (Mocked for simulation). |
| `new_root` | `TEXT` (Hex) | The new State Root resulting from this batch (32 bytes). |
| `status` | `TEXT` | Initial status must be `'Discovered'`. |
| `da_mode` | `TEXT` | `'calldata'` or `'blob'`. |
| `attempts` | `INTEGER` | Initialize to `0`. |
| `created_at` | `TIMESTAMPTZ` | Timestamp. |
| `updated_at` | `TIMESTAMPTZ` | Timestamp. |

**Example Insert:**
```sql
INSERT INTO batches (id, data_file, new_root, status, da_mode, attempts, created_at, updated_at)
VALUES ('uuid-v4', 'path/to/data', '0x123...abc', 'Discovered', 'blob', 0, NOW(), NOW());
```

## Running the Simulation

1.  **Start Services:**
    ```bash
    docker compose up --build
    ```

2.  **Verify Progress:**
    *   **Deploy:** Watch the `setup` logs to confirm contracts are deployed.
    *   **Generate:** Watch `executor-mock` logs (`Generated Batch ...`).
    *   **Submit:** Watch `submitter` logs. You should see:
        *   `Processing batch ... Status: Discovered`
        *   `Status: Proved`
        *   `Status: Submitted`
        *   `Tx mined ...`

3.  **Verify On-Chain:**
    To manually verify the state root on the `l1-node` container, you can run the verification script locally (pointing to the docker port):

    ```bash
    cd contracts
    npx hardhat run scripts/verify-state.ts --network localhost
    ```
    *(Note: Since the mock executor generates random roots, the verification script might just show the *latest* root. A robust check involves querying the logs or checking the `batches` table status = `Confirmed`).*

4.  **Stop:**
    ```bash
    docker compose down -v
    ```
    *(Use `-v` to clear the Postgres volume).*
