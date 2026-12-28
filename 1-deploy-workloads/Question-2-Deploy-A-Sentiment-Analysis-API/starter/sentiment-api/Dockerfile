# ============================================================
# Stage 1: builder
# Installs the dependencies and downloads the model.
# ============================================================
FROM python:3.15-slim AS builder

# Pin Poetry's version so every build behaves the same
ARG POETRY_VERSION=2.4.1

# POETRY_VIRTUALENVS_IN_PROJECT: create the venv at /app/.venv
# POETRY_NO_INTERACTION: never stop and wait for keyboard input
# PIP_NO_CACHE_DIR: don't keep pip's download cache in the image
ENV POETRY_VIRTUALENVS_IN_PROJECT=true \
    POETRY_NO_INTERACTION=1 \
    PIP_NO_CACHE_DIR=1

RUN pip install "poetry==${POETRY_VERSION}"

WORKDIR /app

# Copy ONLY the dependency files first, so this slow layer is cached
COPY pyproject.toml poetry.lock ./
RUN poetry install --only main --no-root

# Now copy our code and install our own package into the venv
COPY README.md download_model.py ./
COPY src ./src
RUN poetry install --only main

# Download the model into /app/model. This "bakes" the model into the image.
# The model file is saved readable by root only, so let every user read it:
# the app runs as a normal user.
# TODO 1: Save the model in /app/model.
RUN MODEL_DIR=____ .venv/bin/python download_model.py \
    && chmod -R a+rX /app/model

# ============================================================
# Stage 2: runtime
# Only the venv, our code and the model.
# ============================================================
FROM python:3.15-slim AS runtime

# TODO 3: MODEL_DIR is where the app loads the model from. Use /app/model.
# HF_HUB_OFFLINE: never try to download anything while the app runs
# HF_HOME: a folder the app's user may write to
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:$PATH" \
    MODEL_DIR=____ \
    HF_HUB_OFFLINE=1 \
    HF_HOME=/tmp/huggingface

WORKDIR /app

# Create a regular user with no special privileges
RUN useradd --system --no-create-home appuser

COPY --from=builder /app/.venv ./.venv
COPY --from=builder /app/src ./src
# TODO 2: Copy the model folder from the builder stage into ./model.
COPY --from=builder ____ ./model

USER appuser

EXPOSE 8000
# TODO 4: Start the app. Give fastapi run the path to main.py inside the image.
CMD ["fastapi", "run", "____", "--port", "8000"]
