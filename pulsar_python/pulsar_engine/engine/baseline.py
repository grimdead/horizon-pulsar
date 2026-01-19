"""
Jurik Moving Average (JMA) for PULSAR ENGINE
Open-source approximation of Jurik filter used in quant strategies.
"""

import numpy as np
import pandas as pd


def jma(series: pd.Series, length: int = 50, phase: float = 0.0) -> pd.Series:
    """
    Jurik Moving Average approximation.
    
    Args:
        series: price series (pd.Series)
        length: JMA period (baseline window)
        phase: smoothing phase (-100 .. +100), default = 0
    
    Returns:
        pd.Series JMA values
    """

    price = series.to_numpy(dtype=float)
    n = price.size
    jma = np.zeros(n)

    # Jurik parameters
    length = max(1, length)
    beta = 0.45 * (length - 1) / (0.45 * (length - 1) + 2)
    alpha = np.power(beta, 0.25)

    # Convert phase to filter coefficient
    phase_ratio = (phase + 100) / 200

    e0 = np.zeros(n)
    e1 = np.zeros(n)
    e2 = np.zeros(n)

    for i in range(2, n):
        e0[i] = (1 - alpha) * price[i] + alpha * e0[i - 1]
        e1[i] = (price[i] - e0[i]) * (1 - beta) + beta * e1[i - 1]
        e2[i] = (e1[i] - e2[i - 1]) * alpha + e2[i - 1]
        jma[i] = e0[i] + phase_ratio * e2[i]

    return pd.Series(jma, index=series.index)
