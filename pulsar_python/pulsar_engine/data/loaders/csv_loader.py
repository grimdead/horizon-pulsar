import pandas as pd
from pathlib import Path


REQUIRED_COLUMNS = {"open", "high", "low", "close"}


def load_csv(
    path: str | Path,
    time_col: str = "time",
    tz: str | None = None
) -> pd.DataFrame:
    """
    Load OHLC data from CSV into normalized DataFrame.

    Expected columns (case-insensitive):
    - time (or datetime)
    - open, high, low, close
    - volume (optional)

    Returns:
        pd.DataFrame indexed by datetime
    """

    path = Path(path)
    if not path.exists():
        raise FileNotFoundError(f"CSV file not found: {path}")

    df = pd.read_csv(path)

    # Normalize column names
    df.columns = [c.lower() for c in df.columns]

    if time_col.lower() not in df.columns:
        raise ValueError(f"Time column '{time_col}' not found in CSV")

    # Parse datetime
    df[time_col] = pd.to_datetime(df[time_col], utc=True)
    df = df.set_index(time_col)

    if tz:
        df = df.tz_convert(tz)

    # Check OHLC columns
    missing = REQUIRED_COLUMNS - set(df.columns)
    if missing:
        raise ValueError(f"Missing OHLC columns: {missing}")

    # Sort just in case
    df = df.sort_index()

    return df