#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

CHECK_ONLY=0
SKIP_LOCK_VERIFY=0

for arg in "$@"; do
  case "${arg}" in
    --check-only)
      CHECK_ONLY=1
      ;;
    --skip-lock-verify)
      SKIP_LOCK_VERIFY=1
      ;;
    -h|--help)
      echo "Usage: $0 [--check-only] [--skip-lock-verify]"
      exit 0
      ;;
    *)
      echo "[SETUP][ERROR] Unknown argument: ${arg}" >&2
      exit 2
      ;;
  esac
done

echo "============================================================"
echo " Open-Source Environment & Test Automation Suite - Setup"
echo " Workspace: ${REPO_ROOT}"
echo " Mode:      $([ "${CHECK_ONLY}" -eq 1 ] && echo "check-only" || echo "provision-and-verify")"
echo "============================================================"

# Step 1: Verify lockfiles exist and are non-empty
REQ_LOCK="${REPO_ROOT}/lockfiles/requirements.txt"
PKG_LOCK="${REPO_ROOT}/lockfiles/package-lock.json"

if [ ! -s "${REQ_LOCK}" ]; then
  echo "[SETUP][ERROR] Missing or empty lockfile: ${REQ_LOCK}" >&2
  exit 1
fi

if [ ! -s "${PKG_LOCK}" ]; then
  echo "[SETUP][ERROR] Missing or empty lockfile: ${PKG_LOCK}" >&2
  exit 1
fi

echo "[SETUP][INFO] Lockfiles verified: requirements.txt and package-lock.json"

# Step 2: Provision Python virtual environment if missing or not --check-only
if [ -d "/opt/venv" ] && [ -x "/opt/venv/bin/pytest" ]; then
  VENV_DIR="/opt/venv"
else
  VENV_DIR="${REPO_ROOT}/.venv"
fi

if [ "${CHECK_ONLY}" -eq 0 ]; then
  if [ "${VENV_DIR}" = "${REPO_ROOT}/.venv" ]; then
    echo "[SETUP][INFO] Provisioning local virtual environment at ${VENV_DIR}..."
    python3 -m venv "${VENV_DIR}"
    "${VENV_DIR}/bin/pip" install --upgrade pip==24.3.1
    if [ "${SKIP_LOCK_VERIFY}" -eq 1 ]; then
      "${VENV_DIR}/bin/pip" install pytest==8.3.4 pluggy==1.5.0 packaging==24.2 iniconfig==2.0.0
    else
      "${VENV_DIR}/bin/pip" install --require-hashes -r "${REQ_LOCK}"
    fi
  else
    echo "[SETUP][INFO] Pre-built /opt/venv detected; verifying locked packages..."
    if [ "${SKIP_LOCK_VERIFY}" -eq 0 ]; then
      "${VENV_DIR}/bin/pip" check
    fi
  fi

  if [ -f "${REPO_ROOT}/sample_app/package.json" ] && [ -f "${PKG_LOCK}" ] && [ ! -d "${REPO_ROOT}/node_modules" ]; then
    echo "[SETUP][INFO] Installing deterministic Node.js dependencies via npm ci..."
    cp "${REPO_ROOT}/sample_app/package.json" "${REPO_ROOT}/package.json"
    cp "${PKG_LOCK}" "${REPO_ROOT}/package-lock.json"
    npm ci --omit=dev --no-audit --no-fund
    rm -f "${REPO_ROOT}/package.json" "${REPO_ROOT}/package-lock.json"
  fi
fi

# Step 3: Run environment health checks
echo "[SETUP][INFO] Running environment health checks..."
bash "${SCRIPT_DIR}/healthcheck.sh"

echo "[SETUP][SUCCESS] Environment provisioning and health checks completed."