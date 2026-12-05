"""Shared Pytest fixtures for the environment and test automation suite."""

from __future__ import annotations

from pathlib import Path
import pytest


@pytest.fixture(scope="session")
def repo_root() -> Path:
    """Return the root directory of the repository."""
    return Path(__file__).resolve().parent.parent


@pytest.fixture(scope="session")
def lockfiles_dir(repo_root: Path) -> Path:
    """Return the directory containing deterministic dependency lockfiles."""
    return repo_root / "lockfiles"


@pytest.fixture(scope="session")
def scripts_dir(repo_root: Path) -> Path:
    """Return the directory containing setup, healthcheck, and runner scripts."""
    return repo_root / "scripts"