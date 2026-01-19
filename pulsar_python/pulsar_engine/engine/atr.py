"""
ATR-based SL, BE, Trailing.
"""

import pandas as pd
import talib

def atr(high, low, close, period=14):
    return talib.ATR(high, low, close, timeperiod=period)
