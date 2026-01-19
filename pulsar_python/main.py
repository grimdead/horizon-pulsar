"""pulsar_engine.main

Local entry-point for quick *offline* runs.

Why offline:
- Keeps `pytest` and CI stable (no MT5 dependency).
- Lets you validate the whole pipeline from CSV quickly.

MT5 live execution should live in dedicated scripts/modules (executor/) and is
covered by integration tests that are intentionally skipped by default.
"""

from __future__ import annotations

import argparse
from pathlib import Path

from pulsar_engine.engine.model import PulsarModel
from pulsar_engine.data.loaders.csv_loader import load_csv


def build_arg_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="PULSAR ENGINE offline runner (CSV)")
    p.add_argument(
        "--csv",
        type=str,
        required=True,
        help="Path to OHLC CSV (must contain at least: open, high, low, close).",
    )
    p.add_argument("--baseline-length", type=int, default=50)
    p.add_argument("--atr-period", type=int, default=14)
    p.add_argument("--cci-period", type=int, default=26)
    p.add_argument("--chop-threshold", type=float, default=0.2)
    p.add_argument("--use-ao", action="store_true", default=False)
    p.add_argument(
        "--tail",
        type=int,
        default=15,
        help="How many last rows to print.",
    )
    return p


def main() -> int:
    args = build_arg_parser().parse_args()

    csv_path = Path(args.csv)
    if not csv_path.exists():
        raise FileNotFoundError(f"CSV not found: {csv_path}")

    df = load_csv(str(csv_path))

    settings = {
        "baseline_length": args.baseline_length,
        "atr_period": args.atr_period,
        "cci_period": args.cci_period,
        "chop_threshold": args.chop_threshold,
        "use_ao": bool(args.use_ao),
    }

    model = PulsarModel(settings)
    out = model.run(df)

    cols = [
        c
        for c in [
            "close",
            "baseline",
            "atr",
            "cci",
            "ao",
            "trend_up",
            "trend_down",
            "chop_ok",
            "buy_signal",
            "sell_signal",
        ]
        if c in out.columns
    ]

    print(out[cols].tail(args.tail))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
