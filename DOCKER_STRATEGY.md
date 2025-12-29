# Docker Deployment Strategy

This project supports two Docker Compose modes: **Production (Image-based)** and **Development (Source-based)**.

## 1. Production Mode (Default)

This mode pulls pre-built Docker images from the GitHub Container Registry (GHCR). These images are built automatically by GitHub Actions on every push to `main`.

**Usage:**
```bash
docker compose up -d
```

**Services:**
*   `submitter`: Uses `ghcr.io/rollupx-fyp/submitter:latest`.
*   `setup`: Uses `ghcr.io/rollupx-fyp/contracts:latest`.

## 2. Development Mode (Local Debugging)

To debug code changes or test without pushing to GitHub, you can switch to building images locally from your source code.

**How to Enable:**
1.  Open `docker-compose.yml`.
2.  **Uncomment** the `build:` and `volumes:` sections for the service you are working on (`submitter` or `setup`).
3.  **Comment out** the `image:` line.

**Example (Submitter):**
```yaml
  submitter:
    # PROD: Comment this out
    # image: ghcr.io/rollupx-fyp/submitter:latest

    # DEV: Uncomment this
    build: ./submitter
    volumes:
      - ./submitter/src:/app/src # Mount source code for rebuilds (requires cargo-watch or restart)
```

**Rebuilding:**
```bash
docker compose up -d --build
```

## 3. Debugging Tips

*   **Logs:** The `submitter` service is configured with `RUST_LOG=debug` by default in Docker.
    ```bash
    docker compose logs -f submitter
    ```
*   **Shell Access:**
    ```bash
    docker compose exec submitter /bin/bash
    ```
*   **Database:**
    The Postgres port `5432` is exposed to the host. You can connect via `psql`:
    ```bash
    psql -h localhost -U user -d submitter
    ```
