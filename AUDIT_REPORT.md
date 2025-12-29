# Adversarial Review: ZK-Rollup Configurability & Security Audit

**Date:** October 26, 2024
**Auditor:** Jules (Senior Blockchain Systems Architect)
**Target:** FYP "RollupX" Repository

---

## 1. Executive Verdict

**Verdict: FAIL**

The codebase fails to meet the "Configurability" and "Security" requirements. While the configuration schema (`submitter.yaml`) allows specifying research parameters, the runtime logic ignores critical settings (e.g., `archiver_url`, `batch_size`). Most critically, the EIP-4844 implementation is **functionally broken**: it constructs transactions that claim to use Blobs but fails to attach the actual Blob data, which would cause immediate reversion on a compliant L1 chain.

**Single Biggest Risk:**
**Fake EIP-4844 Implementation.** Blob mode selects the Blob DA path, but the submitter uses `FunctionCall::send()` without any blob attachment APIs. Repo-wide search confirms no sidecar / blob attachment code exists. As a result, batches submitted under blob mode carry **0 blobs**, causing `BlobDA`’s `blobhash(0)` check to fail and revert.

---

## 2. Dependency Verification (Cargo.toml)

**Claim:** The Rust Submitter lacks the dependencies required to construct valid EIP-4844 transactions (Blob Sidecars).

**Evidence:** `submitter/Cargo.toml` (Partial Content)
```toml
[dependencies]
ethers = { version = "2", features = ["abigen", "rustls"] }
# Missing: c-kzg (Required for computing blob commitments/proofs)
```

---

## 3. Evidence-Based Audit

### A. Blob DA is "Fake" (Tx Type Mismatch)
**Claim:** Blob mode is selected, but the submitter still sends a non-4844 transaction without blobs.
**Evidence:**
1.  **Submitter Construction:** `submitter/src/infrastructure/da_blob.rs` (Lines 80-90)
    *   *Analysis:* The code uses `FunctionCall::send()` directly. It does not call `.sidecar()` or `.blob_versioned_hashes()`.
    ```rust
    80:        let call = bridge.commit_batch(
    81:            self.da_id(),
    82:            Bytes::new(), // batchData is empty for Blob
    ...
    89:        let pending = call
    90:            .send()
    ```
2.  **L1 Rejection:** `contracts/contracts/da/BlobDA.sol` (Line 34) calls `blobhash(index)`. Since the tx has 0 blobs, this returns `0`. The contract reverts with `NoBlobAttached` (Line 29).

### B. Existing Tests are Mocked
**Claim:** The existing test suite masks the Blob DA failure by using a mock contract.
**Evidence:** `contracts/test/ZKRollupBridge.test.ts`
*   Uses `TestBlobDA` instead of `BlobDA`.
*   Calls `testBlobDA.setMockBlobHash(...)` to inject fake hashes, bypassing the `blobhash` opcode check.

### C. Archiver is "Mocked" (Unused Config)
**Claim:** The `archiver_url` parameter is parsed but never used to send data.
**Evidence:**
*   `grep -r "archiver_url" submitter/src/` -> Only matches `config.rs` (definition) and `startup.rs` (logging).
*   **No HTTP client logic** in `infrastructure/da_blob.rs` reads this URL.

### D. Forced Inclusion is "Placebo"
**Claim:** The `ZKRollupBridge` stores forced transactions but allows the sequencer to ignore them.
**Evidence:**
1.  **Storage:** `contracts/contracts/bridge/ZKRollupBridge.sol` (Line 118) `forceTransaction` stores timestamp.
2.  **Logic:** `contracts/contracts/bridge/ZKRollupBridge.sol` (Line 153) `commitBatch` **does not read** `forcedTxTimestamps`.
*   *Verification:* `grep "forcedTxTimestamps" contracts/contracts/bridge/ZKRollupBridge.sol` shows it is written in `forceTransaction` but **never read** in `commitBatch`.

---

## 4. Documentation Drift Report

| Claim (Docs/Report) | Reality (Code) | Status | Fix Required |
| :--- | :--- | :--- | :--- |
| **"Archiver Service"** | `archiver_url` defined but **unused**. | **Drift** | Implement HTTP POST to archiver in `da_blob.rs`. |
| **"EIP-4844 Support"** | `BlobStrategy` sends **Type-2** txs (no blobs). | **Broken** | Use `c-kzg` to generate sidecars and attach to tx. |
| **"Censorship Resistance"** | `forceTransaction` exists but is **ignored**. | **Broken** | Add `require` check in `commitBatch` for expired forced txs. |
| **"Dynamic Batching"** | `batch_size` defined but **ignored**. | **Drift** | `PostgresStorage::get_pending_batches` uses `SELECT *` without `LIMIT` (Line 155). |

**Evidence for Dynamic Batching:**
`submitter/src/infrastructure/storage_postgres.rs`:
```rust
155:            sqlx::query("SELECT * FROM batches WHERE status != 'Confirmed' AND status != 'Failed'")
```

---

## 5. Action Plan

### P0: Critical Fixes (Must Fix for Functionality)
1.  **Implement Real Blob DA:**
    *   Add `c-kzg` dependency.
    *   Update `BlobStrategy::submit` to read `data_file`, compute commitment, and attach `BlobSidecar`.
2.  **Fix Censorship Resistance:**
    *   Add `forcedTxQueue` (array) to `ZKRollupBridge.sol`.
    *   Add logic in `commitBatch` to check `block.number > forcedTxTimestamps[queue.head]`.

### P1: Data Safety
1.  **Implement Archiver:**
    *   Add HTTP client code to `BlobStrategy` to POST blob data to `archiver_url`.
2.  **Fix Data Loss:**
    *   Add `blob_versioned_hash` column to Postgres schema and `PostgresStorage` implementation.

### P2: Research Features
1.  **Implement Batching:**
    *   Update `PostgresStorage` to respect `batch_size` config.

---

## 6. Red Team Results

**Test 1: Blob DA Failure**
*   **File:** `contracts/test/RedTeam_BlobDA.ts`
*   **Result:** **PASSED** (Confirmed Revert).
*   **Observation:** Calling `commitBatch` with `BlobDA` (Real) and no sidecar results in `NoBlobAttached` error.

**Test 2: Censorship Bypass**
*   **File:** `contracts/test/RedTeam_Censorship.ts`
*   **Result:** **PASSED** (Confirmed Vulnerability).
*   **Observation:** Sequencer successfully committed a batch despite an expired forced transaction existing in the queue.

---

## 7. Evidence Capture Appendix

**Line Number Evidence:**

*   `submitter/src/infrastructure/da_blob.rs`:
    ```
    80:        let call = bridge.commit_batch(
    81:            self.da_id(),
    82:            Bytes::new(), // batchData is empty for Blob
    ...
    89:        let pending = call
    90:            .send()
    ```

*   `contracts/contracts/bridge/ZKRollupBridge.sol`:
    ```
    118:    function forceTransaction(bytes32 _txHash) external {
    ...
    153:    function commitBatch(
    ```

*   `contracts/contracts/da/BlobDA.sol`:
    ```
    33:    function _getBlobHash(uint8 index) internal view virtual returns (bytes32) {
    34:        return blobhash(index);
    ```

**Grep Evidence:**
*   `grep -r "sidecar" submitter/src/` -> (Empty)
*   `grep -r "batch_size" submitter/src/` -> Only matches `config.rs`.
