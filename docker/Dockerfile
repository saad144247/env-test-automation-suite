# syntax=docker/dockerfile:1.7

# ==============================================================================
# Stage 1: Base OS + System Dependencies + Python & Node.js Runtime
# ==============================================================================
FROM python:3.12-slim-bookworm AS base

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    NODE_ENV=production \
    PATH="/opt/venv/bin:/usr/local/bin:${PATH}"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
        bash \
        jq \
        procps \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
        | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" \
        > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

# ==============================================================================
# Stage 2: Dependency Builder (Deterministic Python & Node.js Provisioning)
# ==============================================================================
FROM base AS builder

RUN python3 -m venv /opt/venv

COPY lockfiles/requirements.txt /tmp/requirements.txt
RUN /opt/venv/bin/pip install --upgrade pip==24.3.1 \
    && /opt/venv/bin/pip install --require-hashes -r /tmp/requirements.txt

COPY sample_app/package.json /tmp/package.json
COPY lockfiles/package-lock.json /tmp/package-lock.json
RUN cp /tmp/package.json /workspace/package.json \
    && cp /tmp/package-lock.json /workspace/package-lock.json \
    && npm ci --omit=dev --no-audit --no-fund \
    && mkdir -p /workspace/node_modules \
    && rm -f /workspace/package.json /workspace/package-lock.json

# ==============================================================================
# Stage 3: Final Reproducible Runtime & Verification Image
# ==============================================================================
FROM base AS runtime

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /workspace/node_modules /workspace/node_modules

COPY sample_app /workspace/sample_app
COPY tests /workspace/tests
COPY scripts /workspace/scripts
COPY lockfiles /workspace/lockfiles
COPY pytest.ini /workspace/pytest.ini

RUN chmod +x /workspace/scripts/*.sh \
    && useradd --create-home --shell /bin/bash appuser \
    && chown -R appuser:appuser /workspace

USER appuser

HEALTHCHECK --interval=10s --timeout=5s --start-period=5s --retries=3 \
    CMD ["/workspace/scripts/healthcheck.sh"]

ENTRYPOINT ["/workspace/scripts/run_tests.sh"]
CMD ["--all"]