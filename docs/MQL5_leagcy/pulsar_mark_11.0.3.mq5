//+------------------------------------------------------------------+
//|                  PULSAR MARK10 v11.0                             |
//|          Baseline (JMA) + CCI + AO + ATR Strategy                |
//|          Full Trend Logic + TP1/BE + ATR trailing                |
//+------------------------------------------------------------------+
#property strict
#property version   "11.0"
#property description "MARK10 v11.0 – NNFX-style ATR Trend System with JMA Baseline"
#property link       "https://pulsar-project/mark10"


//==================================================================
//                 ========== INPUT PARAMETERS =========
//==================================================================
input int    InpATR_Period_H4   = 23;    // ATR period (H4) (InpATR_Period_H4)
input double InpATR_SL_Mult     = 3.2;   // SL = ATR * Mult (InpATR_SL_Mult)
input double InpATR_TP_Mult     = 0.75;  // TP = ATR * Mult (InpATR_TP_Mult)
input double InpTP1_Mult_ATR    = 0.90;  // TP1 = ATR * Mult (InpTP1_Mult_ATR)
input double InpBE_Offset_ATR   = 0.10;  // BE Offset = ATR * Offset (InpBE_Offset_ATR)
input double InpTrail_Mult_ATR  = 1.20;  // ATR Trailing multiplier (InpTrail_Mult_ATR)

input bool   InpUseTP1_BE       = true;  // Enable TP1 → BE logic (InpUseTP1_BE)
input bool   InpUseATR_Trailing = true;  // Enable ATR trailing (InpUseATR_Trailing)

// ---------------- Baseline JMA Parameters -----------------------
input int    InpJMA_Length      = 50;    // JMA baseline length (InpJMA_Length)
input int    InpJMA_Phase       = 0;     // JMA phase (InpJMA_Phase)

// ---------------- Filters ---------------------------
input int    InpCCI_Period      = 50;    // CCI(50) confirmation (InpCCI_Period)
input bool   InpUseAO_Filter    = true; // AO trend confirmation (InpUseAO_Filter)
input double InpChop_ATR_Filter = 0.30; // Chop zone size (ATR%) (InpChop_ATR_Filter)


// ---------------- Risk Settings ---------------------
input bool   InpUseAutoLot      = false; 
input double InpRiskPercent     = 1.0;   // Risk % per trade (InpRiskPercent)
input double InpFixedLot        = 0.01;  // If AutoLot=false (InpFixedLot)

input bool   InpDebugMode = false;   // Diagnostic CSV logging



// ---------------- Logging ---------------------------
input bool   InpLogCSV          = false;
int      diag_handle = INVALID_HANDLE;
string   diag_filename = "";
bool     diag_initialized = false;



//==================================================================
//                 ========== GLOBAL HANDLES =========
//==================================================================
int hATR   = INVALID_HANDLE;
int hCCI   = INVALID_HANDLE;
int hAO    = INVALID_HANDLE;

// JMA будет встроенным индикатором → хэндл не нужен,
// мы будем вычислять его прямо в коде.
// --- JMA historical buffer (stores full line) ---
double jmaLine[]; 



void InitDiagnosticCSV()
{
   if(!InpDebugMode) return;

   datetime now = TimeCurrent();
   string timestamp = TimeToString(now, TIME_DATE|TIME_MINUTES|TIME_SECONDS);
   StringReplace(timestamp, ":", "-");
   StringReplace(timestamp, " ", "_");

   diag_filename = "pulsar_diag_" + timestamp + ".csv";

   diag_handle = FileOpen(diag_filename, FILE_WRITE|FILE_CSV);
   if(diag_handle == INVALID_HANDLE)
   {
      Print("PULSAR_DIAG: ERROR opening file: ", diag_filename);
      return;
   }

   Print("PULSAR_DIAG: logging to File: ", diag_filename);

   // write headers
   FileWrite(diag_handle,
      "time",
      "price",
      "jma",
      "atr",
      "cci",
      "trend_up",
      "trend_dn",
      "zero_cross_up",
      "zero_cross_dn",
      "chop_ok",
      "signal_buy_ready",
      "signal_sell_ready"
   );

   diag_initialized = true;
}


//==================================================================
//                  CORRECT JMA IMPLEMENTATION (A VERSION)
//   This version computes JMA for the full history and supports
//   shift-based access correctly.
//==================================================================

void CalculateJMAHistory()
{
   int bars = Bars(_Symbol, PERIOD_H4);
   if(bars < InpJMA_Length + 5)
      return;

   ArrayResize(jmaLine, bars);

   // Coefficients
   double length = MathMax(1.0, InpJMA_Length);
   double phase  = MathMax(-100.0, MathMin(100.0, InpJMA_Phase));
    
   double beta  = 0.45 * (length - 1) / (0.45 * (length - 1) + 2.0);
   double alpha = MathPow(beta, MathSqrt(2.0));
   double phaseRatio = phase / 100.0;

   // Fill JMA sequentially from oldest bar to newest
   for(int i = bars - 1; i >= 0; i--)
   {
      double price = iClose(_Symbol, PERIOD_H4, i);

      if(i == bars - 1)
      {
         // initialize JMA with first price
         jmaLine[i] = price;
      }
      else
      {
         double prev = jmaLine[i + 1];
         double jma  = (1.0 - alpha) * price + alpha * prev;
         jma        += (jma - prev) * phaseRatio;

         jmaLine[i] = jma;
      }
   }
}


double GetJMA(int shift = 0)
{
   int bars = Bars(_Symbol, PERIOD_H4);
   if(shift < 0 || shift >= bars)
      return 0.0;

   return jmaLine[shift];
}



//+------------------------------------------------------------------+
//|      ========== SIGNALS & FILTERS (BASELINE + CONFIRMATION) =====
//+------------------------------------------------------------------+

//==================================================================
//                    GET INDICATOR VALUES
//==================================================================

// --- ATR(H4)
double GetATR(int shift=0)
{
   double buf[];
   if(CopyBuffer(hATR,0,shift,1,buf) > 0)
      return buf[0];
   return 0.0;
}

// --- CCI
double GetCCI(int shift=0)
{
   double buf[];
   if(CopyBuffer(hCCI,0,shift,1,buf) > 0)
      return buf[0];
   return 0.0;
}

// --- AO (Awesome Oscillator)
double GetAO(int shift=0)
{
   double buf[];
   if(CopyBuffer(hAO,0,shift,1,buf) > 0)
      return buf[0];
   return 0.0;
}


//==================================================================
//                    BASELINE (JMA) TREND LOGIC
//==================================================================

// Цена выше JMA → бычий режим
bool TrendUp(int shift=0)
{
   double price = iClose(_Symbol, PERIOD_H4, shift);
   double jma   = GetJMA(shift);
   return (price > jma);
}

// Цена ниже JMA → медвежий режим
bool TrendDown(int shift=0)
{
   double price = iClose(_Symbol, PERIOD_H4, shift);
   double jma   = GetJMA(shift);
   return (price < jma);
}


//==================================================================
//                    CONFIRMATION: CCI CROSS ZERO
//==================================================================

// CCI пересекает ноль снизу вверх → BUY confirmation
bool CCI_Long()
{
   double cci0 = GetCCI(0);
   double cci1 = GetCCI(1);

   return (cci1 < 0 && cci0 > 0);
}

// CCI пересекает ноль сверху вниз → SELL confirmation
bool CCI_Short()
{
   double cci0 = GetCCI(0);
   double cci1 = GetCCI(1);

   return (cci1 > 0 && cci0 < 0);
}


//==================================================================
//                    CONFIRMATION: AO TREND FILTER
//==================================================================
bool AO_Long()
{
   if(!InpUseAO_Filter) return true;
   return (GetAO(0) > 0);
}

bool AO_Short()
{
   if(!InpUseAO_Filter) return true;
   return (GetAO(0) < 0);
}


//==================================================================
//                    CHOP ZONE FILTER (ANTI-RANGE)
//==================================================================
//
// Логика: избегаем входов, когда цена последние N баров
// была слишком близко к baseline — рынок в «болоте».
//
// threshold = ATR * InpChop_ATR_Filter (например 0.3 ATR)
//
//==================================================================

bool NoChopZone()
{
   double atr = GetATR(0);
   if(atr <= 0) return false;

   double threshold = atr * InpChop_ATR_Filter;

   for(int i=0; i<3; i++)    // анализ последних 3 свечей
   {
      double price = iClose(_Symbol, PERIOD_H4, i);
      double jma   = GetJMA(i);

      if(MathAbs(price - jma) < threshold)
         return false;   // мы в chop → вход запрещён
   }

   return true; // вход разрешён
}


//==================================================================
//                 FINAL BUY / SELL SIGNALS
//==================================================================

// ---------------------------- BUY LOGIC --------------------------
bool SignalBUY()
{
   if(!TrendUp())       return false;
   if(!CCI_Long())      return false;
   if(!AO_Long())       return false;
   if(!NoChopZone())    return false;

   return true;
}

// ---------------------------- SELL LOGIC -------------------------
bool SignalSELL()
{
   if(!TrendDown())     return false;
   if(!CCI_Short())     return false;
   if(!AO_Short())      return false;
   if(!NoChopZone())    return false;

   return true;
}

//+------------------------------------------------------------------+
//|                       TRADE ENTRY LOGIC                         |
//+------------------------------------------------------------------+

//==================================================================
//                      ORDER / POSITION HELPERS
//==================================================================

//==============================================================
//            Проверка открытой BUY позиции
//==============================================================
bool HasBuy()
{
    int total = PositionsTotal();

    for(int i = total - 1; i >= 0; i--)
    {
        // Получаем символ позиции по индексу
        string sym = PositionGetSymbol(i);

        // Фильтр по текущему символу
        if(sym != _Symbol)
            continue;

        long type = PositionGetInteger(POSITION_TYPE);

        if(type == POSITION_TYPE_BUY)
            return true;
    }

    return false;
}



//==============================================================
//            Проверка открытой SELL позиции
//==============================================================
bool HasSell()
{
    int total = PositionsTotal();

    for(int i = total - 1; i >= 0; i--)
    {
        string sym = PositionGetSymbol(i);

        if(sym != _Symbol)
            continue;

        long type = PositionGetInteger(POSITION_TYPE);

        if(type == POSITION_TYPE_SELL)
            return true;
    }

    return false;
}



//==================================================================
//                     LOT SIZE CALCULATION (AutoLot)
//==================================================================
double CalculateLot(double sl_points)
{
   if(!InpUseAutoLot)
      return InpFixedLot;

   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double riskMoney = balance * (InpRiskPercent/100.0);
   if(riskMoney <= 0) return InpFixedLot;

   // Стоимость пункта на 1 лоте
   double pipValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);

   if(pipValue <= 0) return InpFixedLot;

   // SL в деньгах для 1 лота
   double slMoney = sl_points * pipValue;

   if(slMoney <= 0) return InpFixedLot;

   double lot = riskMoney / slMoney;

   // ограничение по минимальному/максимальному лоту брокера
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);

   lot = MathMax(minLot, MathMin(lot, maxLot));

   // округление к ближайшему шагу
   lot = MathFloor(lot/step)*step;

   return lot;
}


//==================================================================
//                     ORDER SEND WRAPPER
//==================================================================

bool OpenOrder(ENUM_ORDER_TYPE type, double lot, double sl, double tp)
{
   MqlTradeRequest req;
   MqlTradeResult  res;
   ZeroMemory(req);
   ZeroMemory(res);

   req.action   = TRADE_ACTION_DEAL;
   req.symbol   = _Symbol;
   req.volume   = lot;
   req.magic    = 987654;      // MAGIC NUMBER (можно поменять)
   req.type     = type;
   req.price    = (type == ORDER_TYPE_BUY
                   ? SymbolInfoDouble(_Symbol, SYMBOL_ASK)
                   : SymbolInfoDouble(_Symbol, SYMBOL_BID));

   req.sl       = sl;
   req.tp       = tp;
   req.deviation = 20;        // допустимое отклонение цены

   bool ok = OrderSend(req, res);

   if(!ok || res.retcode != TRADE_RETCODE_DONE)
   {
      Print("❌ OrderSend failed: ", res.retcode);
      return false;
   }

   Print("✔ Order opened: Ticket=", res.order, " Type=", type, " Lot=", lot);
   return true;
}



//==================================================================
//                      BUY ENTRY LOGIC
//==================================================================
void TryOpenBuy()
{
   if(HasBuy())  return;     // BUY уже есть
   if(HasSell()) return;     // запрещаем хеджирование
   if(!SignalBUY()) return;  // нет сигнала

   double atr = GetATR(0);
   if(atr <= 0) return;

   double entry = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

   double sl = entry - atr * InpATR_SL_Mult;
   double tp = entry + atr * InpATR_TP_Mult;

   double sl_points = MathAbs(entry - sl) / _Point;
   double lot = CalculateLot(sl_points);

   OpenOrder(ORDER_TYPE_BUY, lot, sl, tp);
}


//==================================================================
//                      SELL ENTRY LOGIC
//==================================================================
void TryOpenSell()
{
   if(HasSell()) return;
   if(HasBuy())  return;
   if(!SignalSELL()) return;

   double atr = GetATR(0);
   if(atr <= 0) return;

   double entry = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   double sl = entry + atr * InpATR_SL_Mult;
   double tp = entry - atr * InpATR_TP_Mult;

   double sl_points = MathAbs(entry - sl) / _Point;
   double lot = CalculateLot(sl_points);

   OpenOrder(ORDER_TYPE_SELL, lot, sl, tp);
}

//+------------------------------------------------------------------+
//|                 ============ TRADE MANAGEMENT ============       |
//+------------------------------------------------------------------+

//==================================================================
//                     SAFE STOP MODIFICATION
//==================================================================
// Корректно изменяет SL/TP, проверяет стоп-уровни брокера и тики
//------------------------------------------------------------------

bool SafePositionModify(double new_sl, double new_tp)
{
   if(!PositionSelect(_Symbol))
      return false;

   double price_open = PositionGetDouble(POSITION_PRICE_OPEN);
   ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);

   // --- Получаем stop level брокера
   //double stopLevelPoints  = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double stopLevelPoints  = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);

   double minDistance     = stopLevelPoints * _Point;

   // --- Ask/Bid
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   // --- Проверка BUY
   if(type == POSITION_TYPE_BUY)
   {
      // SL не может быть выше Ask
      if(new_sl > ask - minDistance)
         new_sl = ask - minDistance;

      // TP не может быть ниже Bid
      if(new_tp < bid + minDistance)
         new_tp = bid + minDistance;
   }

   // --- Проверка SELL
   if(type == POSITION_TYPE_SELL)
   {
      if(new_sl < bid + minDistance)
         new_sl = bid + minDistance;

      if(new_tp > ask - minDistance)
         new_tp = ask - minDistance;
   }

   // --- Посылаем модификацию
   MqlTradeRequest req;
   MqlTradeResult  res;
   ZeroMemory(req);
   ZeroMemory(res);

   req.action   = TRADE_ACTION_SLTP;
   req.symbol   = _Symbol;
   req.sl       = new_sl;
   req.tp       = new_tp;
   req.magic    = 987654;

   bool ok = OrderSend(req, res);

   if(!ok || res.retcode != TRADE_RETCODE_DONE)
   {
      Print("❌ Modify SL/TP failed: ", res.retcode, " SL=", new_sl, " TP=", new_tp);
      return false;
   }

   return true;
}



//==================================================================
//                     MOVE STOP TO BREAKEVEN
//==================================================================
//
// Логика: если TP1 достигнут,
// SL → BE + offset.
//------------------------------------------------------------------

bool MoveToBE(double be_price)
{
   if(!PositionSelect(_Symbol))
      return false;

   double tp  = PositionGetDouble(POSITION_TP);
   double sl  = PositionGetDouble(POSITION_SL);
   ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);

   // Проверка текущего SL — если он уже выше BE — не трогаем
   if(type == POSITION_TYPE_BUY)
   {
      if(sl >= be_price) return false;
      return SafePositionModify(be_price, tp);
   }
   else
   {
      if(sl <= be_price) return false;
      return SafePositionModify(be_price, tp);
   }
}



//==================================================================
//                         ATR TRAILING STOP
//==================================================================
//
// Трейлинг активен после BE (или параллельно TP1).
// Перетягивает SL ближе к цене, но не дальше от BE.
//------------------------------------------------------------------

bool ApplyATRTrailing()
{
   if(!InpUseATR_Trailing)
      return false;

   if(!PositionSelect(_Symbol))
      return false;

   ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
   double entry = PositionGetDouble(POSITION_PRICE_OPEN);
   double sl    = PositionGetDouble(POSITION_SL);
   double tp    = PositionGetDouble(POSITION_TP);

   double atr = GetATR(0);
   if(atr <= 0) return false;

   double trailDistance = atr * InpTrail_Mult_ATR;

   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

   double new_sl;

   if(type == POSITION_TYPE_BUY)
   {
      new_sl = bid - trailDistance;

      // Не опускаем ниже BE
      double be = entry + atr * InpBE_Offset_ATR;
      if(new_sl < be)
         new_sl = be;

      if(new_sl > sl + _Point)   // чтобы не дёргать SL каждый тик
         return SafePositionModify(new_sl, tp);
   }
   else
   {
      new_sl = ask + trailDistance;

      double be = entry - atr * InpBE_Offset_ATR;
      if(new_sl > be)
         new_sl = be;

      if(new_sl < sl - _Point)
         return SafePositionModify(new_sl, tp);
   }

   return false;
}



//==================================================================
//                 TRADE MANAGEMENT CONTROLLER
//==================================================================
//
// Общий контроллер, вызов из OnTick:
// 1. Проверяет TP1 → BE
// 2. Проверяет ATR-трейлинг
//------------------------------------------------------------------

void ManageOpenPosition()
{
   if(!PositionSelect(_Symbol)) 
      return;

   ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
   double entry    = PositionGetDouble(POSITION_PRICE_OPEN);
   double sl       = PositionGetDouble(POSITION_SL);
   double tp       = PositionGetDouble(POSITION_TP);
   double atr      = GetATR(0);
   if(atr <= 0) return;

   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

   // ====== 1) TP1 → BE логика ========
   if(InpUseTP1_BE)
   {
      double tp1;

      if(type == POSITION_TYPE_BUY)
      {
         tp1 = entry + atr * InpTP1_Mult_ATR;

         if(bid >= tp1)   // TP1 достигнут
         {
            double be = entry + atr * InpBE_Offset_ATR;
            MoveToBE(be);
         }
      }
      else
      {
         tp1 = entry - atr * InpTP1_Mult_ATR;

         if(ask <= tp1)
         {
            double be = entry - atr * InpBE_Offset_ATR;
            MoveToBE(be);
         }
      }
   }

   // ====== 2) ATR Trailing ========
   ApplyATRTrailing();
}

void DebugLogBar(
   datetime t,
   double price,
   double jma,
   double atr,
   double cci,
   bool trend_up,
   bool trend_dn,
   bool zero_up,
   bool zero_dn,
   bool chop_ok,
   bool buy_ready,
   bool sell_ready
)
{
   if(!InpDebugMode) return;
   if(!diag_initialized) return;

   FileWrite(diag_handle,
      TimeToString(t, TIME_DATE|TIME_MINUTES),
      DoubleToString(price, 6),
      DoubleToString(jma, 6),
      DoubleToString(atr, 6),
      DoubleToString(cci, 2),
      trend_up,
      trend_dn,
      zero_up,
      zero_dn,
      chop_ok,
      buy_ready,
      sell_ready
   );
}


//+------------------------------------------------------------------+
//|                   ========== OnInit() =========                  |
//+------------------------------------------------------------------+
int OnInit()
{

   InitDiagnosticCSV();

   CalculateJMAHistory();

   Print("=== PULSAR MARK10 v11.0 initialized ===");

   // --- ATR(H4)
   hATR = iATR(_Symbol, PERIOD_H4, InpATR_Period_H4);
   if(hATR == INVALID_HANDLE)
   {
      Print("❌ Failed to create ATR handle.");
      return(INIT_FAILED);
   }

   // --- CCI
   //hCCI = iCCI(_Symbol, PERIOD_H4, InpCCI_Period);
   hCCI = iCCI(_Symbol, PERIOD_H4, InpCCI_Period, PRICE_TYPICAL);

   if(hCCI == INVALID_HANDLE)
   {
      Print("❌ Failed to create CCI handle.");
      return(INIT_FAILED);
   }

   // --- AO (Awesome Oscillator)
   hAO = iAO(_Symbol, PERIOD_H4);
   if(hAO == INVALID_HANDLE)
   {
      Print("❌ Failed to create AO handle.");
      return(INIT_FAILED);
   }

   return(INIT_SUCCEEDED);
}


//+------------------------------------------------------------------+
//|                   ========== OnDeinit() =========                |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   Print("=== PULSAR MARK10 v11.0 deinitialized ===");
}



//+------------------------------------------------------------------+
//|                       ========== OnTick() =========              |
//+------------------------------------------------------------------+
void OnTick()
{
   static datetime lastBarTime = 0;
   MqlRates rates[];

   // Читаем последний бар
   if(CopyRates(_Symbol, PERIOD_H4, 0, 2, rates) < 2)
      return;

   // Если новый бар → торгуем
   if(lastBarTime != rates[0].time)
   {
       lastBarTime = rates[0].time;
   
       // ---- RAW VALUES ----
       double price = rates[1].close;
       double jma   = GetJMA(1);
       double atr   = GetATR(1);
       double cci0  = GetCCI(0);
       double cci1  = GetCCI(1);
       double cci2  = GetCCI(2);
   
       // ---- LOGICAL SIGNAL COMPONENTS ----
       bool trend_up  = TrendUp(1);
       bool trend_dn  = TrendDown(1);
   
       bool zero_up   = (cci2 < 0 && cci1 > 0);
       bool zero_dn   = (cci2 > 0 && cci1 < 0);
   
       bool chop_ok   = NoChopZone();
   
       bool buy_ready  = trend_up && zero_up && (cci1 > 0) && chop_ok;
       bool sell_ready = trend_dn && zero_dn && (cci1 < 0) && chop_ok;
   
       // ---- LOG to CSV ----
       DebugLogBar(
           rates[1].time,
           price,
           jma,
           atr,
           cci1,
           trend_up,
           trend_dn,
           zero_up,
           zero_dn,
           chop_ok,
           buy_ready,
           sell_ready
       );
   
       // ---- CALCULATE JMA for NEXT BAR ----
       CalculateJMAHistory();
   
       // ---- MANAGE EXISTING POSITION ----
       ManageOpenPosition();
   
       // ---- TRY TO OPEN BUY/SELL ----
       TryOpenBuy();
       TryOpenSell();
   }




}