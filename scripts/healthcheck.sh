#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [ -d "/workspace/sample_app" ]; then
  BASE_DIR="/workspace"
else
  BASE_DIR="${REPO_ROOT}"
fi

PASS_COUNT=0
FAIL_COUNT=0

log_pass() {
  echo "[HEALTH][PASS] $1"
  PASS_COUNT=$((PASS_COUNT + 1))
}

log_fail() {
  echo "[HEALTH][FAIL] $1" >&2
  FAIL_COUNT=$((FAIL_COUNT + 1))
}

# 1. Verify Python runtime & pytest
if command -v python3 >/dev/null 2>&1; then
  PY_VER="$(python3 --version 2>&1)"
  if python3 - <<'PY' >/dev/null 2>&1
import sys
assert sys.version_info >= (3, 10), f"Unsupported Python {sys.version}"
import pytest
PY
  then
    log_pass "Python and pytest available (${PY_VER})"
  else
    log_fail "Python >=3.10 or pytest missing (${PY_VER})"
  fi
else
  log_fail "python3 binary not found in PATH"
fi

# 2. Verify Node.js & npm runtime
if command -v node >/dev/null 2>&1 && command -v npm >/dev/null 2>&1; then
  NODE_VER="$(node --version 2>&1)"
  NPM_VER="$(npm --version 2>&1)"
  if node -e "process.exit(Number(process.versions.node.split('.')[0]) >= 18 ? 0 : 1)" >/dev/null 2>&1; then
    log_pass "Node.js and npm available (node=${NODE_VER}, npm=${NPM_VER})"
  else
    log_fail "Node.js major version must be >= 18 (found ${NODE_VER})"
  fi
else
  log_fail "node or npm binary not found in PATH"
fi

# 3. Verify required project files and lockfiles
REQUIRED_PATHS=(
  "${BASE_DIR}/sample_app/app.py"
  "${BASE_DIR}/tests/test_smoke.py"
  "${BASE_DIR}/tests/test_integration.py"
  "${BASE_DIR}/lockfiles/requirements.txt"
  "${BASE_DIR}/lockfiles/package-lock.json"
  "${BASE_DIR}/pytest.ini"
)

MISSING_PATHS=0
for path in "${REQUIRED_PATHS[@]}"; do
  if [ ! -e "${path}" ]; then
    log_fail "Missing required path: ${path}"
    MISSING_PATHS=$((MISSING_PATHS + 1))
  fi
done

if [ "${MISSING_PATHS}" -eq 0 ]; then
  log_pass "All required repository files and lockfiles present"
fi

# 4. Verify writable workspace directory
PROBE_FILE="${BASE_DIR}/.healthcheck_probe.$$"
if touch "${PROBE_FILE}" 2>/dev/null && rm -f "${PROBE_FILE}" 2>/dev/null; then
  log_pass "Workspace is writable"
else
  log_fail "Workspace is not writable"
fi

echo "[HEALTH][SUMMARY] passed=${PASS_COUNT} failed=${FAIL_COUNT}"

if [ "${FAIL_COUNT}" -gt 0 ]; then
  exit 1
fi
exit 0