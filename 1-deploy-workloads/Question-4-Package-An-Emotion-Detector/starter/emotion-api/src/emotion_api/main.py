"""Emotion API: detects the main emotion in a piece of text."""

import os
from contextlib import asynccontextmanager

from fastapi import FastAPI
from pydantic import BaseModel, Field
from transformers import pipeline

# The folder that holds the model. download_model.py saves it there.
MODEL_DIR = os.environ.get("MODEL_DIR", "model")

# The model, loaded once when the app starts
models = {}


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Load the model before the app accepts any request.
    # This takes a few seconds.
    models["classifier"] = pipeline("text-classification", model=MODEL_DIR)
    yield
    models.clear()


app = FastAPI(
    title="Emotion API",
    description="Detects the main emotion in a piece of text: anger, disgust, fear, joy, neutral, sadness or surprise.",
    version="1.0.0",
    lifespan=lifespan,
)


class TextIn(BaseModel):
    """The request body: the text to analyse."""

    text: str = Field(min_length=1, max_length=1000)


@app.get("/")
def about():
    """Describe what this API does."""
    return {"app": "Emotion API", "model_dir": MODEL_DIR}


@app.get("/healthz")
def health():
    """Report that the API is running and the model is loaded."""
    return {"status": "ok"}


@app.post("/predict")
def predict(body: TextIn):
    """Return the main emotion in the text, for example joy or anger."""
    result = models["classifier"](body.text)[0]
    return {"label": result["label"], "score": round(result["score"], 4)}
