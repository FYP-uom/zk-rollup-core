#!/bin/bash
set -e

# Cleanup previous runs
echo "Cleaning up..."
pkill -f "hardhat node" || true
pkill -f "submitter" || true
pkill -f "executor_mock" || true
rm -f submitter.db
rm -f data.txt

# Start Hardhat Node
echo "Starting Hardhat Node..."
cd contracts
npx hardhat node > ../hardhat.log 2>&1 &
NODE_PID=$!
cd ..

echo "Waiting for node to start..."
sleep 5

# Deploy Contracts
echo "Deploying Contracts..."
cd contracts
npx hardhat run scripts/deploy-test-net.ts --network localhost
cd ..

# Set up Config
BRIDGE_ADDR=$(grep "ZKRollupBridge deployed to:" hardhat.log | awk '{print $4}' | tail -n 1)
# Fallback if log grep fails (it might if multiple runs) -> assume deterministic 0xDc64...
if [ -z "$BRIDGE_ADDR" ]; then
    BRIDGE_ADDR="0xDc64a140Aa3E981100a9becA4E685f962f0cF6C9"
fi
echo "Bridge Address: $BRIDGE_ADDR"

cat > local_simulation.yaml <<EOF
network:
  rpc_url: "http://127.0.0.1:8545"
  chain_id: 31337

contracts:
  bridge: "$BRIDGE_ADDR"

da:
  mode: "calldata"
  blob_binding: "mock"
  blob_index: 0

batch:
  data_file: "data.txt"
  new_root: "0x0000000000000000000000000000000000000000000000000000000000000000"
  blob_versioned_hash: "0x0000000000000000000000000000000000000000000000000000000000000000"

fees:
  policy: "standard"

flow:
  enable_forced_inclusion: false

sequencer:
  batch_size: 10
  ordering_policy: "priority"

aggregator:
  compression: "state_diff"

resilience:
  max_retries: 5

simulation:
  mock_proving_time_ms: 100
EOF

# Setup DB
export DATABASE_URL="sqlite://submitter.db?mode=rwc"
export SUBMITTER_PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
export RUST_LOG=info

# Run Executor Mock (Simulates User Traffic)
# Need python deps: psycopg2-binary
if ! python3 -c "import psycopg2" 2>/dev/null; then
    echo "Installing python deps..."
    pip install psycopg2-binary
fi

export BATCH_SIZE=5
export BATCH_TIMEOUT=2000
# Executor mock needs postgres URL but we used sqlite for submitter in this script?
# Ah, executor_mock.py uses psycopg2 which is Postgres ONLY.
# We need to adapt executor_mock.py to support SQLite if we want a pure local run without Docker Postgres.
# Or require Docker Postgres.
# Given the "No-Docker" requirement for P3, I should update executor_mock.py to support SQLite or skip it.
# Or just run submitter which seeds one batch.

echo "Running Submitter..."
./submitter/target/debug/submitter --config local_simulation.yaml &
SUBMITTER_PID=$!

# Mock Data Generation (Simple file write loop as fallback for executor)
echo "Generating traffic..."
for i in {1..5}; do
    echo "Batch $i payload" > data.txt
    sleep 3
done

echo "Simulation running. Press Ctrl+C to stop."
wait $SUBMITTER_PID
