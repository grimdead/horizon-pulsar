"""
CCI confirmation logic for PULSAR.
"""

import pandas as pd
import talib

def cci(series_high, series_low, series_close, period=26) -> pd.Series:
    return talib.CCI(series_high, series_low, series_close, timeperiod=period)
