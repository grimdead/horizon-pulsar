import pytest

pytest.skip(
    "MT5 integration test — run manually on market open",
    allow_module_level=True
)



import pandas as pd
import MetaTrader5 as mt5

from pulsar_engine.engine.model import PulsarModel


def test_full_engine_pipeline():
    # --- MT5 init ---
    assert mt5.initialize(), "MT5 not initialized"

    symbol = "EURUSD"
    timeframe = mt5.TIMEFRAME_H1
    bars = 1000

    # --- ENSURE SYMBOL IS AVAILABLE ---
    if not mt5.symbol_select(symbol, True):
        mt5.shutdown()
        raise AssertionError(f"Symbol {symbol} not available in Market Watch")

    rates = mt5.copy_rates_from_pos(symbol, timeframe, 0, bars)

    # --- STRONG GUARDS ---
    assert rates is not None, "MT5 returned None (symbol history not available)"
    assert len(rates) > 0, "MT5 returned empty history"

    df = pd.DataFrame(rates)

    required_cols = {"open", "high", "low", "close"}
    assert required_cols.issubset(df.columns), f"Missing columns: {required_cols - set(df.columns)}"

    # --- Settings ---
    settings = {
        "baseline_length": 50,
        "atr_period": 14,
        "cci_period": 26,
        "chop_threshold": 0.2,
        "use_ao": True,
    }

    model = PulsarModel(settings)
    out = model.run(df)

    for col in [
        "baseline",
        "atr",
        "cci",
        "ao",
        "trend_up",
        "trend_down",
        "chop_ok",
        "buy_signal",
        "sell_signal",
    ]:
        assert col in out.columns, f"Missing column: {col}"
