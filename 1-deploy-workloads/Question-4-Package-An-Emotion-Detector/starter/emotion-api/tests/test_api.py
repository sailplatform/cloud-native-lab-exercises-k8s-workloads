"""Tests for the Emotion API.

They use the real model, so run download_model.py first.
"""

import pytest
from fastapi.testclient import TestClient

from emotion_api.main import app


@pytest.fixture(scope="module")
def client():
    # "with" runs the app's start-up code, which loads the model
    with TestClient(app) as c:
        yield c


def test_healthz(client):
    response = client.get("/healthz")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_joy(client):
    response = client.post("/predict", json={"text": "I am so happy today!"})
    assert response.status_code == 200
    assert response.json()["label"] == "joy"


def test_anger(client):
    response = client.post("/predict", json={"text": "This makes me so angry. I hate waiting in line!"})
    assert response.json()["label"] == "anger"


def test_empty_text_is_rejected(client):
    response = client.post("/predict", json={"text": ""})
    assert response.status_code == 422
