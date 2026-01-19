from pulsar_engine.engine.model import PulsarModel
from pulsar_engine.engine.backtest.backtest_engine import BacktestEngine
from pulsar_engine.data.loaders.csv_loader import load_csv


def test_backtest_engine_runs():
    df = load_csv("pulsar_engine/data/datasets/sample_EURUSD_H1.csv")

    settings = {
        "baseline_length": 3,
        "atr_period": 3,
        "cci_period": 3,
        "chop_threshold": 0.2,
        "use_ao": True,
    }

    model = PulsarModel(settings)
    df = model.run(df)

    engine = BacktestEngine()
    trades = engine.run(df)

    assert trades is not None
    assert isinstance(trades, list)
