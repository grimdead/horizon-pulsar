PULSAR MARK11 — NNFX ATR/JMA Trend System for MetaTrader 5 [HORIZON MLOps/Quant]

A strategy of Quant/MLOps fund «Горизонт»

📌 Overview

PULSAR MARK11 — полностью переписанная версия советника MARK10.
Стратегия основана на методологии NNFX v2 и сочетает:

JMA Baseline (тренд)
CCI (конфирмация входа)
AO (дополнительный тренд-фильтр)
ATR-risk управление
TP1 → BE → ATR-Trailing
Полный модульный дизайн

Версия разработана как часть проекта HORIZON MLOps/Quant, подготовлена для будущей интеграции в ML-аналитику, расширенной тестинг-системы и Git-ориентированной разработки.

🚀 Key Features

JMA Baseline (встроенная реализация) — без iCustom
CCI(50) zero-cross confirmation
AO direction filter
Chop-zone ATR фильтр (anti-range)
ATR StopLoss / TakeProfit
TP1 → BreakEven Logic
ATR Trailing Stop
Полный контроль стопов через SafePositionModify
Поддержка AutoLot и FixedLot
Одна сделка на символ (исключён hedging)

🧠 Architecture (high-level)

Согласно docs/4_architecture_mark11.md:

Modules:
/src/indicators — JMA, ATR, CCI, AO
/src/signals — сигнальные блоки
/src/entry — входы
/src/management — BE, trailing, stop-modify

pulsar_mark11.mq5 — точка входа и логика OnTick

Data flow:
Prices → Indicators → Signals → Entry → Management → Exit

📄 Documentation

Хранится в /docs:

2_spec_mark11.md — логика стратегии
2_spec_mark11.md
3_datasheet_mark11.md — описание данных и ML-подходы
3_datasheet_mark11.md
4_architecture_mark11.md — архитектура кода
4_architecture_mark11
5_version_history_mark11.md — история версий MARK10 → MARK11
5_version_history_mark11

🛠 Installation & Usage

Скопировать pulsar_mark11.mq5 в:
MQL5/Experts/PULSAR/

Открыть в MetaEditor → скомпилировать
Запустить в MT5 Strategy Tester
Рекомендуемый таймфрейм: H4

Параметры оптимизации: ATR multipliers, TP1, BE offset, trailing multipliers

✔ Version

MARK11 v1.0.0 (актуальная)

📈 Next Steps (Roadmap)

Вынести JMA в отдельный модуль
Добавить unit-тесты (MQL5 + Python offline tests)
Подготовить IS → OOS тесты
Сформировать baseline-профиль входов/выходов
Интеграция в QUASAR ML-pipeline (Python)

📦 Project Structure
pulsar-mark11/
│
├── docs/
├── src/
│ ├── indicators/
│ ├── signals/
│ ├── entry/
│ ├── management/
│ └── pulsar_mark11.mq5
│
├── build/ex5/
├── tests/
└── README.md

📝 License

Internal R&D of HORIZON Quant/MLOps Project.
Не предназначено для публичного распространения.
