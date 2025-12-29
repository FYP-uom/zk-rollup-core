# Bug Tracking & Testing Log

## Context
- Date: 2024-05-22
- Branch/commit: Current
- Environment: Local Hardhat, Rust, Node.js
- Services: contract / submitter
- Goal of session: Restore local testing pipeline and verify end-to-end integration.

---

## Running Checklist
- [x] Read `LOCAL_TESTING.md`
- [x] Read other referenced `.md` docs
- [x] Map interfaces (contract <-> submitter)
- [x] Run smoke tests (Created `verify-state.ts` and `generate-mock-batch.ts`)
- [x] Run integration tests end-to-end
- [x] Verify both services work together
- [x] Document all issues + fixes
- [x] Confirm no repeated attempts without new hypothesis

---

# Iteration Log

## Iteration 1
### Hypothesis
The `simulate-submitter.ts` script mentioned in `LOCAL_TESTING.md` is missing or renamed.

### What I tried (exact)
- Command(s): `grep -r "simulate-submitter" .`, `find . -name "*simulate*"`, checked `package.json`.
- Config/env changes: None.
- Code changes (files + diff summary): None.

### What happened (observed)
- Confirmed file is missing. Only references were in `LOCAL_TESTING.md`.

### Diagnosis
- The documentation was outdated or the file was deleted. Need to recreate the workflow.

### Fix applied
- Decided to create new scripts (`deploy-test-net.ts`, `generate-mock-batch.ts`) to replace the functionality and integrate with the actual Rust submitter.

---

## Iteration 2
### Hypothesis
I can run the Rust submitter against local Hardhat if I provide the correct config.

### What I tried (exact)
- Created `contracts/scripts/deploy-test-net.ts` to deploy contracts and `TestBlobDA`.
- Created `contracts/scripts/generate-mock-batch.ts` to generate `submitter/local_test.yaml`.
- Ran `cargo run ...`.

### What happened (observed)
- **Issue 1:** Missing `DATABASE_URL` and `SUBMITTER_PRIVATE_KEY` env vars.
- **Issue 2:** `local_test.yaml` had relative path `../submitter/test_data.txt` which failed resolution from root.
- **Issue 3:** Submitter panicked on binding metrics port (address in use) during retries.
- **Issue 4:** Submitter failed with "Invalid proof format: Invalid hex".

### Diagnosis
- **Issue 4 Root Cause:** The `MockProofProvider` in `submitter/src/infrastructure/prover_mock.rs` was returning `"mock_proof_data"`, which is not valid hex. The `contracts.rs` parser expects a valid hex string of exactly 256 bytes.

### Fix applied
- **Config:** Fixed paths in `generate-mock-batch.ts`.
- **Env:** Exported required env vars.
- **Code:** Updated `prover_mock.rs` to return `00...00` (512 chars) as a valid dummy proof.
- **Data:** Deleted `data/submitter.db` to clear the failed batch state.

### Verification
- Re-ran Submitter.
- Logs showed `Status: Submitted`.
- Ran `contracts/scripts/verify-state.ts`.
- **Result:** `✅ SUCCESS: State Root matches expected value.`

---

## Iteration 3
### Hypothesis
Rust integration tests (`tests/lifecycle.rs`) should pass, but `cargo test` failed initially.

### What I tried (exact)
- Ran `cargo test`.
- Encountered compilation errors in `tests/lifecycle.rs`.

### What happened (observed)
- `MockDaStrategy` missing trait implementations (`da_id`, `compute_commitment`, `encode_da_meta`).
- `Orchestrator::new` missing `BridgeReader` argument.
- Runtime panic in `tests/lifecycle.rs`: `Batch::new` called with wrong argument order (`new_root` vs `data_hash`), causing "Invalid character 'h'" parsing error in Orchestrator.

### Fix applied
- Implemented missing trait methods in `MockDaStrategy`.
- Added `MockBridgeReader` and updated `Orchestrator::new` call.
- Corrected argument order in `Batch::new` in `tests/lifecycle.rs`.

### Verification
- Ran `cargo test`.
- All tests passed.

---

# Issues List (rolling)
## Issue 1: Missing simulation script
- Status: Fixed (Replaced with new workflow)

## Issue 2: Invalid Mock Proof format
- Severity: High
- Affects: submitter (local testing)
- Root cause: `MockProofProvider` returned invalid hex.
- Fix: Updated to return valid 256-byte hex string.
- Verification: End-to-end test passed.

## Issue 3: Broken Rust Tests
- Severity: Medium
- Affects: submitter (CI/CD)
- Root cause: Outdated test code (`lifecycle.rs`) not synced with main code changes.
- Fix: Updated test code to match current architecture.
- Verification: `cargo test` passed.
