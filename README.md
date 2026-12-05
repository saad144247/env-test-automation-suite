# Open-Source Environment & Test Automation Suite

A reproducible development environment and automated verification toolkit designed for open-source Python/Node.js repositories to eliminate environment drift ("works on my machine") and validate contributor pull requests automatically.

## Overview & How It Works

When a contributor or CI runner starts the environment:

1. **Deterministic Provisioning (`docker/Dockerfile` & `scripts/setup.sh`)**: Installs system utilities, Python 3.12, and Node.js 20 in a multi-stage container build or local virtual environment using SHA-256 hash-locked Python dependencies (`lockfiles/requirements.txt`) and a locked Node.js dependency tree (`lockfiles/package-lock.json`).
2. **Environment Health Verification (`scripts/healthcheck.sh`)**: Validates runtime versions (`python3`, `pytest`, `node`, `npm`), required project paths, lockfile integrity, and workspace write permissions before running tests.
3. **Automated Test Execution (`scripts/run_tests.sh` & `pytest`)**: Executes `@pytest.mark.smoke` and `@pytest.mark.integration` tests against `sample_app/` and emits structured pass/fail diagnostic logs and non-zero exit codes on failure.
4. **Pull Request Gate (`.github/workflows/ci.yml`)**: Builds the runtime image using GitHub Actions cache (`type=gha`), executes health checks, runs smoke and integration tests separately, and validates the full `compose.yml` workflow on every pull request and main-branch push.

## Architecture & Tech Stack

* **Containerization & Orchestration**: Multi-stage `Dockerfile` (`base` -> `builder` -> `runtime` with non-root `appuser` and container `HEALTHCHECK`) + `compose.yml` (`setup` service followed by `verifier` service gated on `service_completed_successfully`).
* **Automation Scripts**: POSIX/Bash scripts (`scripts/setup.sh`, `scripts/healthcheck.sh`, `scripts/run_tests.sh`) with `set -euo pipefail` and clear diagnostic prefixes (`[SETUP]`, `[HEALTH]`, `[RUNNER]`).
* **Deterministic Lockfiles**: `lockfiles/requirements.txt` (with `--hash=sha256:...` digests) and `lockfiles/package-lock.json` (`lockfileVersion: 3`).
* **Testing Framework**: `pytest` configured via `pytest.ini` with `smoke` and `integration` markers and shared fixtures in `tests/conftest.py`.
* **CI/CD**: GitHub Actions workflow in `.github/workflows/ci.yml`.

## Setup Scripts & Local Usage

### Using Docker Compose (Recommended)

```bash
docker compose up --build --abort-on-container-exit --exit-code-from verifier
docker compose down -v