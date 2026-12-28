"""Tests for the Sentiment API.

They use the real model, so run download_model.py first.
"""

import pytest
from fastapi.testclient import TestClient

from sentiment_api.main import app


@pytest.fixture(scope="module")
def client():
    # "with" runs the app's start-up code, which loads the model
    with TestClient(app) as c:
        yield c


def test_healthz(client):
    response = client.get("/healthz")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_positive(client):
    response = client.post("/predict", json={"text": "I love this course!"})
    assert response.status_code == 200
    assert response.json()["label"] == "POSITIVE"


def test_negative(client):
    response = client.post("/predict", json={"text": "This was a terrible experience."})
    assert response.json()["label"] == "NEGATIVE"


def test_empty_text_is_rejected(client):
    response = client.post("/predict", json={"text": ""})
    assert response.status_code == 422
