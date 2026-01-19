"""
PULSAR Signal Logic
"""

def apply_signals(df, chop_threshold: float, use_ao: bool = True):
    # === TREND ===
    df["trend_up"] = df["close"] > df["baseline"]
    df["trend_down"] = df["close"] < df["baseline"]

    # === CHOP FILTER ===
    dist = (df["close"] - df["baseline"]).abs()
    df["chop_ok"] = dist > (df["atr"] * chop_threshold)

    # === CONFIRMATION ===
    df["conf_long"] = df["cci"] > 0
    df["conf_short"] = df["cci"] < 0

    if use_ao:
        df["conf_long"] &= df["ao"] > 0
        df["conf_short"] &= df["ao"] < 0

    # === ENTRY SIGNALS ===
    df["buy_signal"] = df["trend_up"] & df["conf_long"] & df["chop_ok"]
    df["sell_signal"] = df["trend_down"] & df["conf_short"] & df["chop_ok"]

    return df
