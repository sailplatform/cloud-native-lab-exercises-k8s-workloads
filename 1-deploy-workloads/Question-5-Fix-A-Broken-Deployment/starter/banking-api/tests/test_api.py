import pytest
from fastapi.testclient import TestClient
from pytest import approx

from banking_api.interest import calculate_simple_interest
from banking_api.main import app

# A fake browser that sends requests straight to our app,
# without needing to start a real server
client = TestClient(app)


def test_interest_in_years():
    # Our hand-solved example: $1,000 at 5% for 2 years = $100
    assert calculate_simple_interest(1000, 5, 2) == approx(100)


def test_interest_in_months():
    # 24 months should give the same result as 2 years
    assert calculate_simple_interest(1000, 5, 24, "months") == approx(100)


def test_healthz():
    response = client.get("/healthz")
    # 200 is the HTTP status code for "OK"
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_interest_endpoint():
    response = client.get("/interest?principal=1000&rate=5&time=2")
    assert response.status_code == 200
    assert response.json() == {"interest": 100.0, "total": 1100.0}


def test_rejects_negative_principal():
    # pytest.raises checks that the code inside the "with" block
    # raises a ValueError, and that the message matches
    with pytest.raises(ValueError, match="Principal"):
        calculate_simple_interest(-1000, 5, 2)


def test_rejects_unknown_unit():
    # This was our silent bug. Now it must fail loudly.
    with pytest.raises(ValueError, match="Unit"):
        calculate_simple_interest(1000, 5, 2, "weeks")


@pytest.mark.parametrize(
    "query",
    [
        # negative principal
        "principal=-1000&rate=5&time=2",
        # zero principal
        "principal=0&rate=5&time=2",
        # negative rate
        "principal=1000&rate=-5&time=2",
        # rate above 100
        "principal=1000&rate=150&time=2",
        # zero time
        "principal=1000&rate=5&time=0",
        # unknown unit
        "principal=1000&rate=5&time=2&unit=weeks",
        # missing time
        "principal=1000&rate=5",
    ],
)
def test_interest_rejects_invalid_input(query):
    response = client.get(f"/interest?{query}")
    # 422 means "the request was understood, but the data is invalid"
    assert response.status_code == 422
