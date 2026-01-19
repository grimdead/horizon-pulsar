from pulsar_engine.engine.model import PulsarModel
from pulsar_engine.data.loaders.csv_loader import load_csv


def test_engine_with_csv():
    df = load_csv(
        "pulsar_engine/data/datasets/sample_EURUSD_H1.csv"
    )

    settings = {
        "baseline_length": 3,
        "atr_period": 3,
        "cci_period": 3,
        "chop_threshold": 0.2,
        "use_ao": True,
    }

    model = PulsarModel(settings)
    out = model.run(df)

    assert "buy_signal" in out.columns
    assert "sell_signal" in out.columns
    assert len(out) == len(df)
