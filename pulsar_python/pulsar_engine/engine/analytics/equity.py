import pandas as pd
from pulsar_engine.engine.backtest.trade import Trade


def compute_equity_curve(
    trades: list[Trade],
    initial_capital: float = 0.0
) -> pd.DataFrame:
    """
    Convert list of trades into equity curve.

    Returns DataFrame with:
    - time
    - trade_pnl
    - cumulative_pnl
    - equity
    """

    if not trades:
        return pd.DataFrame(
            columns=["time", "trade_pnl", "cumulative_pnl", "equity"]
        )

    records = []
    cumulative = 0.0

    for trade in trades:
        pnl = trade.pnl()
        cumulative += pnl

        records.append({
            "time": trade.exit_time,
            "trade_pnl": pnl,
            "cumulative_pnl": cumulative,
            "equity": initial_capital + cumulative
        })

    df = pd.DataFrame(records)
    df = df.sort_values("time").reset_index(drop=True)

    return df