from dataclasses import dataclass
import pandas as pd


@dataclass
class Trade:
    direction: str        # "long" | "short"
    entry_time: pd.Timestamp
    entry_price: float
    exit_time: pd.Timestamp | None = None
    exit_price: float | None = None

    def pnl(self) -> float:
        if self.exit_price is None:
            return 0.0
        if self.direction == "long":
            return self.exit_price - self.entry_price
        else:
            return self.entry_price - self.exit_price
