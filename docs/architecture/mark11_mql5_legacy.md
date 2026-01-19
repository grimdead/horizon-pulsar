# PULSAR MARK 11 — MQL5 Legacy Architecture (Final)

This document describes the final working state of the MQL5 version (v11.0.8)
before the strategic transition to Python.

MQL5 version is preserved as:

- baseline reference
- signal verification model
- execution semantics reference
- historical artefact of MARK 11 development

All further development is performed in Python as part of
'Horizon Quant – PULSAR Engine'.

Reason for migration:

- CFD limitations of RFD instruments
- non-deterministic SL/TP mechanics
- limited debugging capabilities
- lack of ML, data pipelines, and backtesting infrastructure
- inability to ensure reproducible execution quality
