from pulsar_engine.engine.analytics.equity import compute_equity_curve
from pulsar_engine.engine.backtest.trade import Trade
import pandas as pd


def test_equity_curve_computation():
    trades = [
        Trade(
            direction="long",
            entry_time=pd.Timestamp("2023-01-01 00:00"),
            entry_price=1.10,
            exit_time=pd.Timestamp("2023-01-01 01:00"),
            exit_price=1.12,
        ),
        Trade(
            direction="short",
            entry_time=pd.Timestamp("2023-01-01 02:00"),
            entry_price=1.15,
            exit_time=pd.Timestamp("2023-01-01 03:00"),
            exit_price=1.13,
        ),
    ]

    equity = compute_equity_curve(trades, initial_capital=1000)

    assert len(equity) == 2
    assert equity.iloc[-1]["equity"] == 1000 + (0.02 + 0.02)