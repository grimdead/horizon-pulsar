from pulsar_engine.engine.baseline import jma
from pulsar_engine.engine.indicators import atr, cci, ao

import pandas as pd
import numpy as np


def test_jma_runs():
    s = pd.Series(np.random.random(500))
    out = jma(s, length=50)
    assert len(out) == len(s)
    assert not out.isna().all()


def test_indicators():
    n = 300
    high = pd.Series(np.random.random(n) + 1)
    low = high - (np.random.random(n) * 0.5)
    close = (high + low) / 2

    out_atr = atr(high, low, close)
    out_cci = cci(high, low, close)
    out_ao = ao(high, low)

    assert len(out_atr) == n
    assert len(out_cci) == n
    assert len(out_ao) == n
