# The only time units our formula understands
VALID_UNITS = ("years", "months")


def calculate_simple_interest(
    principal: float,
    rate_percent: float,
    time: float,
    unit: str = "years",
) -> float:
    """Calculate simple interest using I = P x r x t.

    Args:
        principal: The amount borrowed or deposited. Must be greater than 0.
        rate_percent: The annual interest rate as a percentage, from 0 to 100.
        time: How long the money is borrowed or deposited. Must be greater than 0.
        unit: Either "years" or "months". Defaults to "years".

    Returns:
        The interest earned or owed.

    Raises:
        ValueError: If any input breaks the rules above.
    """
    # Check every input before doing any math
    if principal <= 0:
        raise ValueError("Principal must be greater than 0.")
    if not 0 <= rate_percent <= 100:
        raise ValueError("Rate must be between 0 and 100.")
    if time <= 0:
        raise ValueError("Time must be greater than 0.")
    if unit not in VALID_UNITS:
        raise ValueError(f"Unit must be one of {VALID_UNITS}.")

    # Convert the percentage to a decimal: 5 -> 0.05
    rate = rate_percent / 100

    # Convert months to years if needed: 24 -> 2
    # This is now safe, because unit can only be "years" or "months"
    years = time / 12 if unit == "months" else time

    # Apply the formula: I = P x r x t
    return principal * rate * years
