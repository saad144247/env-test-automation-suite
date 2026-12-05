"""Integration tests verifying healthcheck script, Node runtime bridge, and status payload."""

from __future__ import annotations

import os
from pathlib import Path
import subprocess
import pytest

from sample_app.app import build_status_payload, run_node_health_probe


@pytest.mark.integration
def test_node_health_probe_returns_expected_structure() -> None:
    """Verify Python can invoke Node.js and parse structured JSON output."""
    payload = run_node_health_probe()
    assert payload["ok"] is True
    assert payload["runtime"] == "node"
    assert isinstance(payload["version"], str)
    assert payload["version"].startswith("v")


@pytest.mark.integration
def test_build_status_payload_includes_runtime_metadata(monkeypatch: pytest.MonkeyPatch) -> None:
    """Verify service status payload reflects environment configuration and Node health."""
    monkeypatch.setenv("APP_ENV", "ci-integration")
    status = build_status_payload(service_name="pr-gate")
    assert status["service"] == "pr-gate"
    assert status["status"] == "healthy"
    assert status["environment"] == "ci-integration"
    assert status["node"]["ok"] is True


@pytest.mark.integration
def test_healthcheck_script_exits_zero(scripts_dir: Path) -> None:
    """Verify scripts/healthcheck.sh runs cleanly and reports zero failures."""
    healthcheck_path = scripts_dir / "healthcheck.sh"
    assert healthcheck_path.is_file()

    cmd = ["bash", str(healthcheck_path)] if os.name == "nt" else [str(healthcheck_path)]
    proc = subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        timeout=20,
        check=False,
    )
    assert proc.returncode == 0, f"healthcheck failed:\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}"
    assert "[HEALTH][SUMMARY] passed=" in proc.stdout
    assert "failed=0" in proc.stdout