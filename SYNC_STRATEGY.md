# Multi-Repo Sync Strategy

This project follows a "Multi-Repo" architecture to separate concerns while maintaining a unified "Core" environment for integration testing and orchestration.

## Repositories

| Component | Repository URL | Purpose |
| :--- | :--- | :--- |
| **Core** | *(This Repo)* | Integration, Docker Compose, Scripts, Documentation |
| **Contracts** | `https://github.com/RollupX-FYP/contracts` | Solidity Smart Contracts, Hardhat Tests |
| **Submitter** | `https://github.com/RollupX-FYP/submitter` | Rust Submitter Service, Unit Tests |

## 1. Setup Strategy: Git Submodules

To replace the manual copies with auto-syncing repositories, we use **Git Submodules**.

### Conversion Steps (One-Time Setup)

If you have existing folders `contracts` and `submitter` that are manual copies, follow these steps to convert them:

```bash
# 1. Backup manual copies (just in case)
mv contracts contracts_backup
mv submitter submitter_backup

# 2. Add Submodules
git submodule add https://github.com/RollupX-FYP/contracts.git contracts
git submodule add https://github.com/RollupX-FYP/submitter.git submitter

# 3. Initialize
git submodule update --init --recursive
```

## 2. Developer Workflow

### Pulling Updates (Sync Down)
To get the latest code from all repositories:

```bash
make pull
# Or manually:
# git pull --recurse-submodules
# git submodule update --remote --merge
```

### Working on Code
1.  **Edit** code in `contracts/` or `submitter/` directories.
2.  **Commit** changes **inside the submodule**:
    ```bash
    cd contracts
    git add .
    git commit -m "feat: new contract logic"
    git push origin main
    cd ..
    ```
3.  **Update Core**:
    ```bash
    git add contracts
    git commit -m "chore: update contracts submodule reference"
    git push
    ```

## 3. Automation Tools

We provide a `Makefile` to simplify these operations.

### Commands

*   `make setup`: Initialize submodules.
*   `make pull`: Update all repos to latest `main`.
*   `make status`: Check for uncommitted changes in submodules.
*   `make dev`: Install dependencies in all submodules.

## 4. CI/CD Integration

The "Core" repo's CI pipeline should checkout submodules to run integration tests:

```yaml
- uses: actions/checkout@v3
  with:
    submodules: recursive
```
