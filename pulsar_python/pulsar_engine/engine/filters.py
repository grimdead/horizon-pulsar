"""
Chop filter and AO trend filter.
"""

import pandas as pd
import talib
import numpy as np

def ao(high, low):
    return talib.MOM((high + low) / 2, timeperiod=5) - \
           talib.MOM((high + low) / 2, timeperiod=34)

def chop_filter(price: pd.Series, baseline: pd.Series, atr: pd.Series, threshold: float):
    dist = (price - baseline).abs()
    return dist > (atr * threshold)
