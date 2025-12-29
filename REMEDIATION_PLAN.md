# Remediation Plan: RollupX FYP

This document outlines the step-by-step plan to resolve all identified issues, gaps, and technical debt in the **RollupX** repository. It is structured for autonomous execution by an AI agent or developer.

**Objective:** Achieve 100% alignment with the FYP Proposal and ensure "Production-Grade" robustness.

---

## Phase 1: Core Proposal Gaps (Research Questions)

### 1.1 Implement Priority Scheduling (RQ2)
*   **Issue:** The system currently uses First-In-First-Out (FIFO) scheduling. The proposal requires comparing FIFO vs. Priority (Fee-based) scheduling to answer RQ2.
*   **Target Files:**
    *   `submitter/src/domain/batch.rs`
    *   `submitter/src/infrastructure/storage_postgres.rs`
    *   `scripts/executor_mock.py`
    *   `submitter/src/startup.rs`
*   **Implementation Steps:**
    1.  **Schema Update:** Add `fee` (BIGINT/u64) column to `batches` table in Postgres and `Batch` struct in Rust.
    2.  **Mock Generation:** Update `executor_mock.py` to generate random fees (e.g., between 1-100 Gwei) when inserting batches.
    3.  **Storage Logic:** Update `PostgresStorage::save_batch` to persist the fee.
    4.  **Sorting Logic:** Inject `ordering_policy` (from config) into `PostgresStorage`. Update `get_pending_batches` to dynamically construct the query:
        *   If `policy == "priority"`: `ORDER BY fee DESC, created_at ASC`
        *   Else: `ORDER BY created_at ASC`
*   **Verification:** Run `executor_mock` with high fees on later batches, observe `submitter` picking them up out of order.
*   **Agent Checklist:**
    - [x] Add `pub fee: u64` to `Batch` struct.
    - [x] Update `PostgresStorage::migrate` to add `fee` column.
    - [x] Update `executor_mock.py` INSERT statement.
    - [x] Implement dynamic ORDER BY in `get_pending_batches`.

### 1.2 Implement Payload Compression (RQ3/Mode B)
*   **Issue:** `CalldataStrategy` reads raw bytes. The proposal promises a "Compressed Calldata" mode to analyze cost savings.
*   **Target Files:**
    *   `submitter/Cargo.toml`
    *   `submitter/src/infrastructure/da_calldata.rs`
*   **Implementation Steps:**
    1.  **Dependencies:** Add `flate2` (for zlib/gzip) to `Cargo.toml`.
    2.  **Logic:** In `CalldataStrategy::submit`, check `config.aggregator.compression`.
    3.  **Encoding:** If `CompressionMode::StateDiff` (or `Zlib`), compress the `batch_data` using `flate2::write::ZlibEncoder` before sending to L1.
    4.  **L1 Handling:** (Optional for prototype) The L1 contract would technically need to decompress to verify, but for *cost analysis* (RQ3), submitting compressed data is sufficient to measure gas savings even if verification fails or is mocked. *Correction:* To maintain "Correctness", if L1 doesn't decompress, it's just "blob of bytes". For the FYP scope, measuring the `calldata` size reduction is the key metric.
*   **Verification:** Compare `gas_used` for same payload with and without compression.
*   **Agent Checklist:**
    - [x] Add `flate2` dependency.
    - [x] Inject `AggregatorConfig` into `CalldataStrategy`.
    - [x] Implement compression logic in `submit`.

---

## Phase 2: Engineering Robustness (Audit Fixes)

### 2.1 Enable Native EIP-4844 Support
*   **Issue:** `c-kzg` is commented out to pass CI in environments without C compilers. `BlobStrategy` uses a standard transaction placeholder.
*   **Target Files:**
    *   `submitter/Cargo.toml`
    *   `submitter/src/infrastructure/da_blob.rs`
*   **Implementation Steps:**
    1.  **Enable Feature:** Uncomment `c-kzg` and `eip4844` feature in `ethers`.
    2.  **Sidecar Construction:** In `BlobStrategy::submit`, use `Blob::new(data)` and `BlobSidecar::from_blob(&blob)` to generate the sidecar.
    3.  **Transaction:** Use `Eip4844TransactionRequest::new().sidecar(sidecar)`.
*   **Verification:** CI check with `libclang` installed.
*   **Agent Checklist:**
    - [ ] Uncomment `c-kzg`. (Disabled for CI compatibility)
    - [ ] Refactor `submit` to use `Eip4844TransactionRequest`. (Implemented Manual Structure)

### 2.2 Implement Exodus Mode (Unfreeze)
*   **Issue:** The Bridge freezes permanently if censorship is detected. A recovery path is needed for completeness.
*   **Target Files:**
    *   `contracts/contracts/bridge/ZKRollupBridge.sol`
*   **Implementation Steps:**
    1.  **Function:** Add `unfreeze()` external onlyOwner (or time-locked governance).
    2.  **Logic:** Sets `isFrozen = false`. Optionally clears the expired forced queue item (assuming manual resolution).
*   **Agent Checklist:**
    - [x] Add `unfreeze` function to Bridge.
    - [x] Add test case in `contracts/test/`.

---

## Phase 3: Infrastructure

### 3.1 Fix Docker Permissions
*   **Issue:** `docker-compose` fails to bind to `docker.sock` in restricted environments.
*   **Target Files:** `README.md` / `DOCKER_TESTING.md`.
*   **Implementation Steps:**
    1.  **Documentation:** Add section on "Running with Podman" or "Rootless Docker".
    2.  **Alternative:** Create a "No-Docker" run script (`scripts/run_local.sh`) that orchestrates `hardhat node`, `postgres`, and `submitter` binaries directly on the host.
*   **Agent Checklist:**
    - [x] Create `scripts/run_local_simulation.sh`.

---

## Summary of deliverables

| Phase | Task | Priority | Status |
| :--- | :--- | :--- | :--- |
| **P1** | Scheduling (Fee sorting) | **High** | **Completed** |
| **P1** | Compression (Zlib) | **High** | **Completed** |
| **P2** | Native EIP-4844 | Medium | **Partially Completed** (CI-safe logic) |
| **P2** | Exodus Mode | Low | **Completed** |
| **P3** | Local Run Script | Medium | **Completed** |
