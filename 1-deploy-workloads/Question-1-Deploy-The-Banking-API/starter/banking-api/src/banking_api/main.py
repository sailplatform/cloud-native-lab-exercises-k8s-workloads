from typing import Annotated, Literal

from fastapi import FastAPI, Query

from banking_api.interest import calculate_simple_interest

# Create the application. The title, description, and version
# appear on the auto-generated documentation page at /docs.
app = FastAPI(
    title="Banking API",
    description="Calculates simple interest on loans and deposits.",
    version="1.0.0",
)


@app.get("/")
def about():
    """Describe what this API does."""
    return {
        "app": "Banking API",
        "description": "Calculates simple interest on loans and deposits.",
        "version": app.version,
    }


@app.get("/healthz")
def health():
    """Report that the API is running and able to respond."""
    return {"status": "ok"}


@app.get("/interest")
def interest(
    principal: Annotated[
        float, Query(gt=0, description="Amount borrowed or deposited")
    ],
    rate: Annotated[
        float, Query(ge=0, le=100, description="Annual interest rate, as a percentage")
    ],
    time: Annotated[
        float, Query(gt=0, description="Length of the loan or deposit")
    ],
    unit: Annotated[
        Literal["years", "months"], Query(description="Unit of time")
    ] = "years",
):
    """Calculate simple interest and the total amount due."""
    # Hand the work to our business logic
    interest_amount = calculate_simple_interest(principal, rate, time, unit)

    # Round to 2 decimal places, since we're dealing with money
    return {
        "interest": round(interest_amount, 2),
        "total": round(principal + interest_amount, 2),
    }
