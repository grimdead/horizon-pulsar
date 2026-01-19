# 🛰 PULSAR MARK11 — Architecture Overview

---

# 1. Основные модули советника

## 1.1 Indicators
- JMA baseline (встроенный)
- CCI
- AO
- ATR

## 1.2 Signal Block
- TrendUp/Down
- CCI cross
- AO trend
- Chop filter
- SignalBUY/SignalSELL

## 1.3 Entry Block
- TryOpenBuy
- TryOpenSell
- AutoLot/FixedLot
- Stop/TP подготовка

## 1.4 Management Block
- MoveToBE
- ATR Trailing
- SafePositionModify
- SanitizeStops

## 1.5 Runtime
- OnInit
- OnTick
- OnDeinit

---

# 2. Data Flow
Prices → Indicators → Signals → Entry → Management → Result


---

# 3. Взаимодействие логики
- OnTick: каждые 4 часа анализ нового бара
- TryOpenBuy/Sell — только 1 сделка за раз
- ManageOpenPosition вызывается при новом баре

---

# 4. Принципы дизайна
- Полностью модульный код
- NNFX логика без отклонений
- Безопасность в стопах
- Полная мультивалютность
