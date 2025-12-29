import psycopg2
import time
import uuid
import os
import random

DB_URL = os.getenv("DATABASE_URL", "postgres://user:password@localhost:5432/submitter")
BATCH_SIZE = int(os.getenv("BATCH_SIZE", 50))
BATCH_TIMEOUT = int(os.getenv("BATCH_TIMEOUT", 5000))

def connect():
    while True:
        try:
            conn = psycopg2.connect(DB_URL)
            print("Connected to Postgres")
            return conn
        except Exception as e:
            print(f"Waiting for Postgres... {e}")
            time.sleep(2)

def main():
    conn = connect()
    cur = conn.cursor()

    print(f"Executor Mock started. BATCH_SIZE={BATCH_SIZE}, TIMEOUT={BATCH_TIMEOUT}ms")

    # Simulate transaction aggregation delay
    # Calculate simple sleep time based on timeout to simulate batch filling
    # In a real system, this would be complex event-driven logic.
    # Here, we just produce batches at a rate that simulates 'full' batches.

    while True:
        try:
            batch_id = str(uuid.uuid4())
            # Random valid 32-byte hex string for new_root
            new_root = "0x" + os.urandom(32).hex()
            data_file = "mock_data.txt"

            # Simulate "Aggregation Time"
            time.sleep(BATCH_TIMEOUT / 1000.0)

            # Insert
            # Note: We match the schema expected by Submitter
            # Random fee between 1 and 100 Gwei
            fee = random.randint(1, 100) * 1_000_000_000

            query = """
                INSERT INTO batches (
                    id, data_file, new_root, status, da_mode,
                    attempts, created_at, updated_at, fee
                ) VALUES (
                    %s, %s, %s, 'Discovered', 'blob',
                    0, NOW(), NOW(), %s
                )
            """
            cur.execute(query, (batch_id, data_file, new_root, fee))
            conn.commit()
            print(f"Generated Batch {batch_id} (Size: {BATCH_SIZE} txs, Fee: {fee} wei)")
        except Exception as e:
            print(f"Error inserting batch: {e}")
            conn.rollback()
            time.sleep(2)

if __name__ == "__main__":
    main()
