FROM python:3.13-slim@sha256:168d3a5d10f2152f8e8d77b6843ac82c22a846cfefeef7afdf9aa630404e82a7 AS python-base

# Only the build stage needs git for the pinned twikit commit.
FROM python-base AS builder
COPY --from=ghcr.io/astral-sh/uv:latest@sha256:b485bd65cc2cf1c9a93b3554012c9c3778cf7b1b5fd3d3096ce9e1226c97e1e6 /uv /bin/
WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*
COPY requirements.lock ./
RUN uv venv --python /usr/local/bin/python /app/.venv \
    && uv pip sync --python /app/.venv/bin/python --strict requirements.lock

FROM python-base
# PyMySQL looks up the runtime UID in passwd at import.
RUN groupadd --gid 1600 app \
    && useradd --uid 1600 --gid 1600 --create-home app
WORKDIR /app
COPY --from=builder /app/.venv /app/.venv
COPY config.py main.py session_store.py ./
ENV PATH="/app/.venv/bin:$PATH" \
    HOME=/home/app \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
USER app
CMD ["python", "main.py"]
