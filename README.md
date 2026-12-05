# Open-Source Environment & Test Automation Suite

[![Environment & Test Automation CI](https://github.com/saad144247/env-test-automation-suite/actions/workflows/ci.yml/badge.svg)](https://github.com/saad144247/env-test-automation-suite/actions/workflows/ci.yml)

A reproducible development environment and automated verification toolkit designed for open-source Python/Node.js repositories to eliminate environment drift ("works on my machine") and validate contributor pull requests automatically.

## Overview & How It Works

When a contributor or CI runner starts the environment:

1. **Deterministic Provisioning (`docker/Dockerfile` & `scripts/setup.sh`)**: Installs system utilities, Python 3.12, and Node.js 20 in a multi-stage container build or local virtual environment using SHA-256 hash-locked Python dependencies (`lockfiles/requirements.txt`) and a locked Node.js dependency tree (`lockfiles/package-lock.json`).
2. **Environment Health Verification (`scripts/healthcheck.sh`)**: Validates runtime versions (`python3`, `pytest`, `node`, `npm`), required project paths, lockfile integrity, and workspace write permissions before running tests.
3. **Automated Test Execution (`scripts/run_tests.sh` & `pytest`)**: Executes `@pytest.mark.smoke` and `@pytest.mark.integration` tests against `sample_app/` and emits structured pass/fail diagnostic logs and non-zero exit codes on failure.
4. **Pull Request Gate (`.github/workflows/ci.yml`)**: Builds the runtime image using GitHub Actions cache (`type=gha`), executes health checks, runs smoke and integration tests separately, and validates the full `compose.yml` workflow on every pull request and main-branch push.

## Architecture & Tech Stack

* **Containerization & Orchestration**: Multi-stage `Dockerfile` (`base` -> `builder` -> `runtime` with container `HEALTHCHECK`) + `compose.yml` (`setup` service followed by `verifier` service gated on `service_completed_successfully`).
* **Automation Scripts**: POSIX/Bash scripts (`scripts/setup.sh`, `scripts/healthcheck.sh`, `scripts/run_tests.sh`) with `set -euo pipefail` and clear diagnostic prefixes (`[SETUP]`, `[HEALTH]`, `[RUNNER]`).
* **Deterministic Lockfiles**: `lockfiles/requirements.txt` (with `--hash=sha256:...` digests) and `lockfiles/package-lock.json` (`lockfileVersion: 3`).
* **Testing Framework**: `pytest` configured via `pytest.ini` with `smoke` and `integration` markers and shared fixtures in `tests/conftest.py`.
* **CI/CD**: GitHub Actions workflow in `.github/workflows/ci.yml`.

## Setup Scripts & Local Usage

### Using Docker Compose (Recommended)

```bash
docker compose up --build --abort-on-container-exit --exit-code-from verifier
docker compose down -v

Using Setup & Runner Scripts Directly

# Check environment and lockfiles without modifying packages
bash scripts/setup.sh --check-only

# Provision local environment and run healthcheck
bash scripts/setup.sh

# Run smoke tests, integration tests, or all tests
bash scripts/run_tests.sh --smoke
bash scripts/run_tests.sh --integration
bash scripts/run_tests.sh --all


Pytest Test Suite
tests/test_smoke.py (@pytest.mark.smoke): Fast unit/sanity checks for normalize_slug, compute_checkout_total, input validation errors, and lockfile presence/integrity.

tests/test_integration.py (@pytest.mark.integration): Cross-runtime checks invoking Node.js from Python (run_node_health_probe, build_status_payload) and executing scripts/healthcheck.sh in a subprocess.

GitHub Actions CI Workflow
The workflow in .github/workflows/ci.yml triggers on pull_request (main, master, develop) and push (main, master), cancels superseded runs in the same ref concurrency group, builds the runtime target with GHA layer caching, runs healthcheck.sh, executes --smoke and --integration suites, and verifies the full compose.yml stack.