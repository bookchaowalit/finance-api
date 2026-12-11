# Build stage: uv.lock pins platform-backend-core to a git commit, so this stage needs git.
FROM python:3.13-slim AS build
COPY --from=ghcr.io/astral-sh/uv:0.13.13 /uv /usr/local/bin/uv
RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*
# Dependencies come from uv.lock (--frozen), so every build installs the versions CI tested.
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never \
    UV_PROJECT_ENVIRONMENT=/opt/venv
WORKDIR /app
COPY pyproject.toml uv.lock README.md ./
COPY src ./src
RUN uv sync --frozen --no-dev --no-editable --no-cache --python /usr/local/bin/python3

# Runtime image: the installed environment only, no git and no uv.
FROM python:3.13-slim
ENV PYTHONUNBUFFERED=1 PATH=/opt/venv/bin:$PATH
COPY --from=build /opt/venv /opt/venv
RUN useradd --system --uid 10001 --no-create-home app
# Image hardening: Debian security fixes newer than the base tag, and no pip in the final image.
RUN apt-get update \
    && apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* \
    && /usr/local/bin/python3 -m pip uninstall -y --disable-pip-version-check pip
USER app
# Nothing secret in the image: the issuer settings arrive as environment variables at runtime.
CMD ["finance-api"]
