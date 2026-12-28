# ============================================================
# Stage 1: builder
# Installs Poetry and our dependencies. This stage is thrown
# away at the end; only the installed app is kept.
# ============================================================
# TODO 1: Name this first stage. Stage 2 copies from it by this name.
FROM python:3.15-slim AS ____

# Pin Poetry's version so every build behaves the same
ARG POETRY_VERSION=2.4.1

# POETRY_VIRTUALENVS_IN_PROJECT: create the venv at /app/.venv,
# so we know exactly where to copy it from later
# POETRY_NO_INTERACTION: never stop and wait for keyboard input
# PIP_NO_CACHE_DIR: don't keep pip's download cache in the image
ENV POETRY_VIRTUALENVS_IN_PROJECT=true \
    POETRY_NO_INTERACTION=1 \
    PIP_NO_CACHE_DIR=1

RUN pip install "poetry==${POETRY_VERSION}"

WORKDIR /app

# Copy ONLY the dependency files first, so this layer is cached
COPY pyproject.toml poetry.lock ./
RUN poetry install --only main --no-root

# Now copy our code and install our own package into the venv
COPY README.md ./
COPY src ./src
RUN poetry install --only main

# ============================================================
# Stage 2: runtime
# A clean, slim image with only what's needed to run the app.
# ============================================================
FROM python:3.15-slim AS runtime

# PYTHONDONTWRITEBYTECODE: don't create .pyc files in the container
# PYTHONUNBUFFERED: send logs straight to the terminal, no delay
# PATH: put the venv first, so "python" and "fastapi" come from it
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:$PATH"

WORKDIR /app

# Create a regular user with no special privileges
RUN useradd --system --no-create-home appuser

# Copy the installed venv and our code from the builder.
# Poetry, pip's leftovers and build files all stay behind.
# TODO 2: Copy the venv from the first stage, by its name.
COPY --from=____ /app/.venv ./.venv
COPY --from=builder /app/src ./src

# From here on, run everything as our regular user
# TODO 3: Switch to the regular user created above.
USER ____

# TODO 4: Document the port the app listens on.
EXPOSE ____
CMD ["fastapi", "run", "src/banking_api/main.py", "--port", "8000"]
