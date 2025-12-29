# Configurability Report

This document details the configuration architecture for the ZK Rollup prototype, specifically separated into the **Submitter Service** (Off-chain) and the **L1 Layer** (On-chain/Node). This design supports the FYP research objectives by allowing fine-grained control over experimental variables.

---

## 1. Submitter Configurability

The Submitter is the core off-chain component responsible for batching transactions, generating proofs, and posting data to L1. Its configuration is hybrid, using **YAML** for structural settings and **Environment Variables** for secrets/infrastructure.

### 1.1 Configuration Mechanisms
*   **YAML (`submitter.yaml`):** Passed via `--config`. Defines the operational logic and research parameters.
*   **Environment Variables (`.env`):** Defines secrets (`SUBMITTER_PRIVATE_KEY`), database connections (`DATABASE_URL`), and logging (`RUST_LOG`).

### 1.2 Configurable Parameters

| Category | Parameter | Description | Research Relevance (RQ) | Mechanism |
| :--- | :--- | :--- | :--- | :--- |
| **Network** | `rpc_url` | L1 JSON-RPC Endpoint. | Connects to Localhost or Sepolia. | YAML |
| | `chain_id` | Chain ID (e.g., 31337, 11155111). | Replay protection. | YAML |
| **Contracts** | `bridge` | Address of `ZKRollupBridge`. | Modularity. | YAML |
| **DA Strategy** | `mode` | `calldata` OR `blob`. | **RQ3:** Empirical comparison of cost/throughput. | YAML |
| | `blob_binding` | `mock` (Local) OR `opcode` (Real). | Enables EIP-4844 experiments without full Beacon chain. | YAML |
| | `archiver_url` | Blob Archiver Service URL. | **RQ3:** Active persistence via HTTP POST for expired blobs. | YAML |
| **Fees** | `policy` | `standard`, `aggressive`, `fixed`. | **RQ2:** Testing latency under congestion. | YAML |
| | `max_blob_fee` | Max price (Gwei) for blobs. | Cost capping experiments. | YAML |
| **Flow Control**| `enable_forced_inclusion` | `true` / `false`. | **RQ2:** Testing censorship resistance paths. | YAML |
| **Resilience** | `max_retries` | Retry attempts before failure. | System stability metrics. | YAML |
| **Simulation** | `mock_proving_time_ms` | Delay in Mock Prover. | **RQ2:** Simulates ZK proof generation latency. | YAML |

---

## 2. L1 Configurability (Layer 1)

The L1 layer encompasses the Ethereum Node (Hardhat/Geth) and the Smart Contracts deployed upon it. Configuration here drives the *environment* in which the Submitter operates.

### 2.1 Configuration Mechanisms
*   **Hardhat Config (`hardhat.config.ts`):** Defines EVM settings and network properties.
*   **Deployment Scripts (`deploy-test-net.ts`):** Orchestrates contract setup and injects dynamic parameters via Environment Variables.

### 2.2 Contracts & DA Modes

| Component | Configuration | Mechanism | Details |
| :--- | :--- | :--- | :--- |
| **EVM** | `evmVersion` | `hardhat.config.ts` | Must be set to `cancun` to support `BLOBHASH` opcode. |
| **Bridge** | `genesisRoot` | Env Var (`GENESIS_ROOT`) | **Dynamic:** Allows changing ZK circuit depth/parameters without code changes. |
| | `forcedInclusionDelay`| Env Var (`FORCE_INCLUSION_DELAY`) | **Dynamic:** Enforces bridge freeze if sequencer ignores forced txs > delay. |
| **DA Provider** | **Calldata** | Deployment Script | Deploys `CalldataDA.sol`. Standard gas cost model. |
| | **Blob** | Deployment Script | Deploys `BlobDA.sol`. Uses EIP-4844 gas model. |
| | **Test Blob** | Deployment Script | Deploys `TestBlobDA.sol`. Mocks blob hashes for local testing lacking Beacon nodes. |
| **Verifier** | `verifier` Address | Deployment Script | Injected into Bridge. Allows swapping MockVerifier vs RealVerifier (Groth16). |

### 2.3 Node & Orchestration

| Parameter | Description | Mechanism |
| :--- | :--- | :--- |
| **Network** | `localhost` vs `sepolia` | CLI Flag (`--network`) |
| **Mining** | Auto-mine vs Interval | `hardhat.config.ts` (Can simulate block times). |
| **Orchestration**| Docker Compose | Defines the topology (`l1-node`, `db`, `submitter`, `archiver`, `executor-mock`). |

---

## 3. Simulation Layer (Mocked Components)

These components are simulated to allow end-to-end testing of throughput and latency without running a full ZK Sequencer.

### 3.1 Sequencer/Executor Simulation
*   **Mechanism:** `executor_mock.py` (Env Vars) & `submitter.yaml` (Active).
*   **Research Relevance:** Controls the "Ingress" path (Batch formation, Aggregation).

| Category | Parameter | Description | Research Relevance (RQ) | Mechanism |
| :--- | :--- | :--- | :--- | :--- |
| **Throughput** | `BATCH_SIZE` | Txs per Batch. Enforced via DB pagination. | **RQ2:** Pareto frontier of Latency vs Throughput. | YAML (`sequencer.batch_size`) |
| **Latency** | `BATCH_TIMEOUT` | Max wait time (ms). | **RQ2:** Impact of low-traffic periods on finality. | Env Var (`executor-mock`) |
| **Payload** | `compression` | `full_tx_data` vs `state_diff`. | **RQ3:** Cost-efficiency of different ZK-Rollup flavors. | YAML (Future/Mock) |

---

## 4. Summary of Experimentation Capabilities

This configuration architecture allows you to run the following controlled experiments for your FYP:

1.  **Baseline (Legacy):** Run Submitter with `da.mode = calldata`. Measure gas/throughput.
2.  **EIP-4844 (Novelty):** Run Submitter with `da.mode = blob`. Measure gas/throughput.
3.  **Stress Test:** Increase Batch frequency via `BATCH_SIZE` / `BATCH_TIMEOUT` in Executor Mock.
4.  **Censorship:** Set `flow.enable_forced_inclusion = true` + Configure L1 `FORCE_INCLUSION_DELAY` to a low value.
