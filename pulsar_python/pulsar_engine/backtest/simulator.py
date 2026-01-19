"""
OHLC-based portfolio backtester.
"""

import pandas as pd

class Backtester:
    def __init__(self, model):
        self.model = model

    def run(self, df: pd.DataFrame):
        df = self.model.run(df)
        # TODO: implement entry logic simulation
        return df
