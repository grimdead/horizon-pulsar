"""
PULSAR Model
Feature pipeline + signal generation
"""

import pandas as pd

from pulsar_engine.engine.baseline import jma
from pulsar_engine.engine.indicators import atr, cci, ao
from pulsar_engine.engine.signals import apply_signals


class PulsarModel:
    def __init__(self, settings: dict):
        self.s = settings

    def run(self, df: pd.DataFrame) -> pd.DataFrame:
        df = df.copy()

        # === FEATURES ===
        df["baseline"] = jma(
            df["close"],
            self.s["baseline_length"],
            phase=0
        )

        df["atr"] = atr(
            df["high"],
            df["low"],
            df["close"],
            self.s["atr_period"]
        )

        df["cci"] = cci(
            df["high"],
            df["low"],
            df["close"],
            self.s["cci_period"]
        )

        df["ao"] = ao(
            df["high"],
            df["low"]
        )

        # === SIGNALS ===
        df = apply_signals(
            df,
            chop_threshold=self.s["chop_threshold"],
            use_ao=self.s.get("use_ao", True)
        )

        return df
