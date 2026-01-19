# 🛰 PULSAR MARK11 — Strategy Specification (v11)
NNFX-style ATR trend system with JMA baseline and structured risk management.

---

# 1. Цель стратегии
Стратегия относится к классу:
- **Trend-following**
- Среднесрочная (H4)
- Низкая торговая частота
- Основной подход — NNFX v2:
  Baseline → Confirmation → Filters → ATR Risk → Trade Management

Цель:
- Ловить устойчивые тренды
- Избегать флетов
- Минимизировать просадку

---

# 2. Таймфрейм
**H4**

Выбран из-за:
- низкого рыночного шума
- высокой устойчивости моделей
- меньшей зависимости от брокеров
- подходящ для ATR-trade management

---

# 3. Условия входа

## 3.1 Baseline (JMA)
Baseline = **JMA(50, Phase 0)**  
- Цена выше JMA → *разрешены BUY*  
- Цена ниже JMA → *разрешены SELL*  
- Запрещены входы при касаниях / флетах

---

## 3.2 Confirmation Indicator: CCI(50)
### BUY:
- CCI пересекает 0 **снизу вверх**

### SELL:
- CCI пересекает 0 **сверху вниз**

---

## 3.3 Trend Filter: AO
### BUY:
- AO > 0  

### SELL:
- AO < 0

Можно отключить параметром.

---

## 3.4 Chop Zone Filter (Anti-Range)
- если цена 3 бара подряд ближе, чем `0.3 ATR` к baseline  
→ вход запрещён

Это защищает от флетов.

---

# 4. Условия выхода

## 4.1 ATR Stop Loss

SL = ATR * SL_Mult

По умолчанию:
- SL_Mult = 3.2

---

## 4.2 ATR Take Profit

TP = ATR * TP_Mult

---

## 4.3 TP1 → BreakEven
TP1:
TP1 = ATR * TP1_Mult


При достижении:
SL = BE ± (ATR * BE_Offset)


---

## 4.4 ATR Trailing Stop
Активируется после BE.
Trailing = ATR * Trail_Mult_ATR

---

# 5. Риск-менеджмент

## Fixed Lot
По умолчанию:
Lot = 0.01

## AutoLot (риск %)
Если включено:
RiskMoney = Balance * (Risk%/100)  
Lot = RiskMoney / (SL_in_money)

---

# 6. Ограничения
- не торговать в пятницу (опционально)
- избегать high-spread условий
- открывать только 1 позицию на символ

---

# 7. Параметры

InpATR_Period_H4  
InpATR_SL_Mult  
InpATR_TP_Mult  
InpTP1_Mult_ATR  
InpBE_Offset_ATR  
InpTrail_Mult_ATR  
InpCCIPeriod  
InpJMA_Length  
InpJMA_Phase  
InpUseTP1_BE  
InpUseATR_Trailing  
InpUseAO_Filter  
InpChop_ATR_Filter  
InpUseAutoLot  
InpRiskPercent  
InpFixedLot