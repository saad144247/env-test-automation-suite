#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

SUITE="all"
EXTRA_ARGS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --smoke)
      SUITE="smoke"
      shift
      ;;
    --integration)
      SUITE="integration"
      shift
      ;;
    --all)
      SUITE="all"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--smoke | --integration | --all] [additional pytest args...]"
      exit 0
      ;;
    *)
      EXTRA_ARGS+=("$1")
      shift
      ;;
  esac
done

export PYTHONPATH="${REPO_ROOT}:${PYTHONPATH:-}"

echo "============================================================"
echo " Test Automation Runner"
echo " Suite: ${SUITE}"
echo "============================================================"

# Step 1: Pre-flight health check
if ! bash "${SCRIPT_DIR}/healthcheck.sh"; then
  echo "[RUNNER][FAIL] Pre-flight healthcheck failed. Aborting test suite." >&2
  exit 1
fi

# Step 2: Select Pytest runner
if [ -x "/opt/venv/bin/pytest" ]; then
  PYTEST_CMD=("/opt/venv/bin/pytest")
elif [ -x "${REPO_ROOT}/.venv/bin/pytest" ]; then
  PYTEST_CMD=("${REPO_ROOT}/.venv/bin/pytest")
elif [ -x "${REPO_ROOT}/.venv/Scripts/pytest.exe" ]; then
  PYTEST_CMD=("${REPO_ROOT}/.venv/Scripts/pytest.exe")
elif command -v pytest >/dev/null 2>&1; then
  PYTEST_CMD=("pytest")
else
  PYTEST_CMD=("python3" "-m" "pytest")
fi

# Step 3: Execute requested test suite
TARGET_ARGS=()
case "${SUITE}" in
  smoke)
    TARGET_ARGS=(-m "smoke" "${REPO_ROOT}/tests/test_smoke.py")
    ;;
  integration)
    TARGET_ARGS=(-m "integration" "${REPO_ROOT}/tests/test_integration.py")
    ;;
  all)
    TARGET_ARGS=("${REPO_ROOT}/tests")
    ;;
esac

set +e
"${PYTEST_CMD[@]}" -c "${REPO_ROOT}/pytest.ini" "${TARGET_ARGS[@]}" "${EXTRA_ARGS[@]}"
TEST_EXIT_CODE=$?
set -e

echo "============================================================"
if [ "${TEST_EXIT_CODE}" -eq 0 ]; then
  echo "[RUNNER][PASS] Verification suite '${SUITE}' passed (exit_code=0)."
else
  echo "[RUNNER][FAIL] Verification suite '${SUITE}' failed (exit_code=${TEST_EXIT_CODE})." >&2
fi
echo "============================================================"

exit "${TEST_EXIT_CODE}"