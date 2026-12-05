"""Core business logic and runtime cross-check helpers for the sample application."""

from __future__ import annotations

import json
import os
import re
import subprocess
from typing import Any


def normalize_slug(value: str) -> str:
    """Convert an arbitrary string into a clean lowercase hyphenated slug."""
    if not isinstance(value, str):
        raise TypeError("value must be a string")
    cleaned = re.sub(r"[^a-zA-Z0-9]+", "-", value.strip().lower()).strip("-")
    if not cleaned:
        raise ValueError("value cannot be empty after normalization")
    return cleaned


def compute_checkout_total(line_items: list[tuple[float, int]], discount_percent: float = 0.0) -> float:
    """Calculate total cost for (unit_price, quantity) pairs with an optional percentage discount."""
    if not 0.0 <= discount_percent <= 100.0:
        raise ValueError("discount_percent must be between 0 and 100")

    subtotal = 0.0
    for unit_price, quantity in line_items:
        if unit_price < 0 or quantity < 0:
            raise ValueError("unit_price and quantity must be non-negative")
        subtotal += float(unit_price) * int(quantity)

    discounted = subtotal * (1.0 - (discount_percent / 100.0))
    return round(discounted, 2)


def run_node_health_probe(timeout_seconds: float = 10.0) -> dict[str, Any]:
    """Execute a lightweight Node.js health probe and parse its JSON response."""
    result = subprocess.run(
        ["node", "-e", "console.log(JSON.stringify({ ok: true, runtime: 'node', version: process.version }))"],
        capture_output=True,
        text=True,
        timeout=timeout_seconds,
        check=False,
    )
    if result.returncode != 0:
        raise RuntimeError(f"Node probe failed (exit={result.returncode}): {result.stderr.strip()}")
    payload = json.loads(result.stdout.strip())
    if not isinstance(payload, dict) or payload.get("ok") is not True:
        raise RuntimeError(f"Unexpected Node probe output: {result.stdout!r}")
    return payload


def build_status_payload(service_name: str = "verification-suite") -> dict[str, Any]:
    """Return a structured status dictionary combining runtime metadata and a Node probe."""
    node_info = run_node_health_probe()
    return {
        "service": service_name,
        "status": "healthy",
        "environment": os.getenv("APP_ENV", "local"),
        "node": node_info,
    }