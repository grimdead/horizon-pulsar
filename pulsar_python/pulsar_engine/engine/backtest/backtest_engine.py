import pandas as pd
from pulsar_engine.engine.backtest.trade import Trade


class BacktestEngine:
    def __init__(self):
        self.trades: list[Trade] = []

    def run(self, df: pd.DataFrame) -> list[Trade]:
        position: Trade | None = None

        for time, row in df.iterrows():
            price = row["close"]

            # --- ENTRY ---
            if position is None:
                if row.get("buy_signal", False):
                    position = Trade(
                        direction="long",
                        entry_time=time,
                        entry_price=price
                    )
                elif row.get("sell_signal", False):
                    position = Trade(
                        direction="short",
                        entry_time=time,
                        entry_price=price
                    )

            # --- EXIT ---
            else:
                if (
                    (position.direction == "long" and row.get("sell_signal", False))
                    or
                    (position.direction == "short" and row.get("buy_signal", False))
                ):
                    position.exit_time = time
                    position.exit_price = price
                    self.trades.append(position)
                    position = None

        # Close last position at end
        if position is not None:
            position.exit_time = df.index[-1]
            position.exit_price = df.iloc[-1]["close"]
            self.trades.append(position)

        return self.trades
