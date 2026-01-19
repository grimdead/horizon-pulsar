# PULSAR ENGINE v1.0 — Horizon Quant

This is the Python implementation of the PULSAR trading system
(previous version MARK 11.0.8 on MQL5 is archived as /docs/mql5_legacy/).

## Modules

- engine/ — strategy logic (baseline, CCI, ATR, signals)
- executor/ — MetaTrader5 execution bridge
- backtest/ — internal OHLC backtester
- data/ — data sources
- config/ — YAML configuration
- research/ — notebooks and experiments

## Goal

Turn MetaTrader5 into an execution engine only,
and move all trading logic, indicators, research and testing to Python.
