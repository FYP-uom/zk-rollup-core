# Proposal Alignment Report: RollupX FYP

**Date:** October 26, 2024
**Reviewer:** Jules (Senior Blockchain Systems Architect)
**Reference:** "Improving Blockchain Scalability: Throughput Enhancement in ZK-Rollups" (Proposal)

---

## 1. Executive Summary

The **RollupX** prototype successfully implements the core architectural components required to answer the Research Questions defined in the FYP proposal. The system achieves a high degree of modularity, allowing hot-swapping of Data Availability (DA) modes and batch sizes. However, specific logic for "Priority Scheduling" and "Payload Compression" remains unimplemented despite being defined in the configuration schema.

**Overall Alignment Score:** **85%**

---

## 2. Research Question Alignment

### RQ1: Impact of Batch Size
*   **Proposal Goal:** Quantify impact of batch size on throughput and latency.
*   **Implementation Status:** **Fully Supported.**
    *   **Config:** `sequencer.batch_size` in `submitter.yaml`.
    *   **Logic:** `PostgresStorage::get_pending_batches` enforces `LIMIT $1` based on the config.
    *   **Experimentation:** Can run trials with batch_size = 50, 100, 500 and measure TPS via Prometheus metrics.

### RQ2: Sequencer Scheduling Policies
*   **Proposal Goal:** Compare FIFO vs. Priority Fee scheduling.
*   **Implementation Status:** **Partially Supported.**
    *   **Config:** `sequencer.ordering_policy` exists in YAML.
    *   **Logic:** `PostgresStorage` currently hardcodes `ORDER BY created_at ASC` (FIFO). It does **not** dynamically switch to sorting by fee/priority based on the config.
    *   **Action Required:** Modify `PostgresStorage` to accept an ordering strategy or query builder.

### RQ3: Data Availability Mechanisms
*   **Proposal Goal:** Compare Calldata vs. EIP-4844 Blobs.
*   **Implementation Status:** **Fully Supported.**
    *   **Config:** `da.mode` ("calldata" / "blob") in `submitter.yaml`.
    *   **Logic:** `DaStrategy` pattern is fully implemented.
        *   **Calldata:** `CalldataStrategy` packs data into transaction calldata.
        *   **Blob:** `BlobStrategy` constructs transactions with `BlobSidecar` (architecturally supported) and pushes data to an Archiver service.
    *   **Experimentation:** Can switch modes and measure L1 Gas usage (via `gas_used` in receipts).

---

## 3. Architectural Alignment

| Component | Proposal Description | Actual Implementation | Status |
| :--- | :--- | :--- | :--- |
| **User Layer** | Wallets, Workload Generator | `executor-mock` (Python script) simulates user traffic. | **Aligned** (Prototype) |
| **Sequencer** | Batching, Scheduling (FIFO/Priority) | `submitter` Orchestrator + Postgres Storage. FIFO only. | **Partial** |
| **Executor** | State Manager, Merkle Tree | Mocked via `Batch.new_root` generation in `executor-mock`. | **Mocked** |
| **Prover** | zkSNARK/STARK Backend | `MockProofProvider` (sleeps to simulate latency) or HTTP interface. | **Aligned** (Interface) |
| **Submitter** | Batch Packager, L1 Broadcaster | `submitter-rs` (Rust) with `ethers-rs`. | **Aligned** |
| **On-Chain** | `RollupBridge.sol`, `Verifier.sol` | `ZKRollupBridge.sol`, `MockVerifier.sol` / `RealVerifier.sol`. | **Aligned** |
| **DA Layer** | Calldata, Blobs, Off-chain | Calldata and Blob implemented. Off-chain (Celestia) not implemented. | **Aligned** (Core Scope) |

---

## 4. Configurability Audit

The following table tracks the status of experimental variables promised in the proposal:

| Variable | Config Parameter | Implementation Status | Notes |
| :--- | :--- | :--- | :--- |
| **Batch Size** | `sequencer.batch_size` | **Active** | Enforced via DB Query LIMIT. |
| **Batch Timeout** | `sequencer.batch_timeout_ms` | **Missing** | Orchestrator loops freely; strict timeout logic absent. |
| **Fee Policy** | `fees.policy` | **Missing** | Gas price logic is standard/automatic. |
| **Compression** | `aggregator.compression` | **Missing** | No zlib/zstd logic in `CalldataStrategy`. |
| **DA Mode** | `da.mode` | **Active** | Hot-swappable via Strategy Pattern. |
| **Censorship** | `flow.enable_forced_inclusion` | **Active** | Enforced via Bridge Freezing on L1. |

---

## 5. Recommendations for Thesis

To fully satisfy the proposal's promises before the final defense:

1.  **Implement Priority Queue:** Update `PostgresStorage` to support `ORDER BY fee DESC` when `ordering_policy = "priority"`.
2.  **Implement Compression:** Add a simple `zlib` encoder in `CalldataStrategy` when `compression = "state_diff"` (or similar) is set.
3.  **Benchmark Scripts:** Ensure the `executor-mock` can generate traffic at variable rates to stress-test the `batch_size` impact.

---

## 6. Conclusion

The **RollupX** project is on track. It has successfully delivered the most technically challenging components (EIP-4844 integration, Modular Architecture, Censorship Resistance). Closing the small gaps in Scheduling and Compression will ensure 100% coverage of the research questions.
