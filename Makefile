.PHONY: help setup pull status dev test simulation

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

setup: ## Initialize submodules (Run once)
	git submodule update --init --recursive

pull: ## Update all submodules to latest remote commits
	git submodule update --remote --merge

status: ## Check git status of Core and Submodules
	@echo "--- Core Repo Status ---"
	@git status -s
	@echo "\n--- Contracts Submodule ---"
	@cd contracts && git status -s
	@echo "\n--- Submitter Submodule ---"
	@cd submitter && git status -s

dev: ## Install dependencies for all components
	@echo "Installing Contracts deps..."
	cd contracts && npm install
	@echo "Checking Submitter deps..."
	cd submitter && cargo check

test: ## Run unit tests in both submodules
	@echo "Testing Contracts..."
	cd contracts && npx hardhat test
	@echo "Testing Submitter..."
	cd submitter && cargo test

simulation: ## Run local end-to-end simulation
	./scripts/run_local_simulation.sh
