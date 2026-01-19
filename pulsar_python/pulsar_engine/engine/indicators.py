"""
Technical indicators for PULSAR ENGINE:
- ATR (Average True Range)
- CCI (Commodity Channel Index)
- AO (Awesome Oscillator)

If TA-Lib is available, we use it.
Otherwise — Numpy fallback implementations.
"""

import numpy as np
import pandas as pd

# Try importing TA-Lib
try:
    import talib

    _HAS_TALIB = True
except ImportError:
    _HAS_TALIB = False


# ============================================================
# ATR — Average True Range
# ============================================================

def atr(high: pd.Series, low: pd.Series, close: pd.Series, period: int = 14) -> pd.Series:
    """
    ATR using TA-Lib or fallback implementation.
    """
    if _HAS_TALIB:
        return pd.Series(talib.ATR(high, low, close, timeperiod=period), index=close.index)

    # --- Fallback ATR (true range smoothing) ---
    idx = close.index
    high = high.to_numpy()
    low = low.to_numpy()
    close = close.to_numpy()

    tr = np.zeros(len(close))
    tr[0] = high[0] - low[0]

    for i in range(1, len(close)):
        tr[i] = max(
            high[i] - low[i],
            abs(high[i] - close[i - 1]),
            abs(low[i] - close[i - 1]),
        )

    # smoothed ATR (RMA / Wilder)
    atr_ = np.zeros(len(close))
    atr_[0] = tr[0]

    alpha = 1 / period
    for i in range(1, len(tr)):
        atr_[i] = atr_[i - 1] + alpha * (tr[i] - atr_[i - 1])

    return pd.Series(atr_, index=idx)


# ============================================================
# CCI — Commodity Channel Index
# ============================================================

def cci(high: pd.Series, low: pd.Series, close: pd.Series, period: int = 20) -> pd.Series:
    """
    CCI for trend confirmation (NNFX-style).
    """
    if _HAS_TALIB:
        return pd.Series(talib.CCI(high, low, close, timeperiod=period), index=close.index)

    # --- Fallback CCI ---
    tp = (high + low + close) / 3
    ma = tp.rolling(period).mean()
    md = (tp - ma).abs().rolling(period).mean()
    cci_ = (tp - ma) / (0.015 * md)
    return cci_


# ============================================================
# AO — Awesome Oscillator
# ============================================================

def ao(high: pd.Series, low: pd.Series) -> pd.Series:
    """
    AO = SMA(5 of median price) − SMA(34 of median price)
    """
    mp = (high + low) / 2
    ao_fast = mp.rolling(5).mean()
    ao_slow = mp.rolling(34).mean()
    return ao_fast - ao_slow
