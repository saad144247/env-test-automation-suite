"""Smoke tests verifying core functions, lockfiles, and runtime sanity."""

from __future__ import annotations

import json
from pathlib import Path
import pytest

from sample_app.app import compute_checkout_total, normalize_slug


@pytest.mark.smoke
def test_normalize_slug_basic() -> None:
    """Verify standard string normalization into a URL/resource slug."""
    assert normalize_slug("  Open Source CI/CD Pipeline!  ") == "open-source-ci-cd-pipeline"


@pytest.mark.smoke
def test_normalize_slug_rejects_empty() -> None:
    """Verify empty or punctuation-only strings raise ValueError."""
    with pytest.raises(ValueError, match="cannot be empty"):
        normalize_slug("   ---   ")


@pytest.mark.smoke
def test_compute_checkout_total_with_discount() -> None:
    """Verify checkout calculation across multiple items and discount percentages."""
    items = [(19.99, 2), (5.50, 3)]
    assert compute_checkout_total(items, discount_percent=10.0) == 50.83


@pytest.mark.smoke
def test_compute_checkout_total_rejects_negative_values() -> None:
    """Verify negative prices, quantities, or invalid discounts raise ValueError."""
    with pytest.raises(ValueError):
        compute_checkout_total([(-1.0, 1)])
    with pytest.raises(ValueError):
        compute_checkout_total([(10.0, -2)])
    with pytest.raises(ValueError):
        compute_checkout_total([(10.0, 1)], discount_percent=150.0)


@pytest.mark.smoke
def test_lockfiles_exist_and_are_valid(lockfiles_dir: Path) -> None:
    """Verify deterministic lockfiles exist and contain valid entries."""
    req_lock = lockfiles_dir / "requirements.txt"
    pkg_lock = lockfiles_dir / "package-lock.json"

    assert req_lock.is_file()
    assert pkg_lock.is_file()

    req_content = req_lock.read_text(encoding="utf-8")
    assert "pytest==" in req_content
    assert "--hash=sha256:" in req_content

    pkg_data = json.loads(pkg_lock.read_text(encoding="utf-8"))
    assert pkg_data.get("lockfileVersion") == 3