// ======================================================================
//  PULSAR MARK 11.0.7 — CLEAN, CFD-SAFE VERSION
//  - JMA-like baseline (LWMA approximation)
//  - CCI confirmation
//  - Optional AO filter
//  - ATR-based SL, BE, Trailing
//  - Single-position, NNFX-style
// ======================================================================

#property strict
#property version   "11.0"
#property description "PULSAR MARK 11.0.7 – NNFX-style EA with CFD-safe execution"

#include <Trade\Trade.mqh>

// ======================================================================
//  INPUT PARAMETERS
// ======================================================================

// --- Trading ---
input double InpLot              = 0.01;   // Lot size
input int    InpMagic            = 20711;  // Magic number

// --- Baseline (JMA-like) ---
input int    InpJMA_Length       = 50;     // JMA length (LWMA proxy)
input int    InpJMA_Shift        = 0;      // Baseline shift (bars)

// --- Confirmation (CCI) ---
input int    InpCCI_Period       = 26;     // CCI confirmation period

// --- ATR Risk Management ---
input int    InpATR_Period       = 14;     // ATR period
input double InpATR_SL_Mult      = 4.0;    // SL = ATR * SL_Mult
input double InpATR_BE_Mult      = 1.0;    // Distance to BE = ATR * BE_Mult
input double InpATR_Trail_Mult   = 2.0;    // Trail = ATR * Trail_Mult

// --- Filters ---
input bool   InpUseAO_Filter     = false;  // Use AO trend filter
input double InpChop_ATR_Filter  = 0.20;   // Min |price-baseline| in ATRs

// --- Debug ---
input bool   InpDebug            = false;  // Print debug info

// ======================================================================
//  GLOBALS
// ======================================================================

CTrade trade;
int    g_hCCI = INVALID_HANDLE;
int    g_hATR = INVALID_HANDLE;
int    g_hAO  = INVALID_HANDLE;
int      g_hBaseline = INVALID_HANDLE;
//datetime g_lastBarTime = 0;

// ======================================================================
//  MARK 11.0.8 — GLOBALS & BAR CONTROL
// ======================================================================

datetime g_lastBarTime = 0;

// Проверка: начался ли новый бар?
bool IsNewBar()
{
   datetime t = iTime(_Symbol, PERIOD_CURRENT, 0);
   if(t != g_lastBarTime)
   {
      g_lastBarTime = t;
      return true;
   }
   return false;
}

// ======================================================================
//  UTILITY: DEBUG PRINT
// ======================================================================

void DPrint(string msg)
{
   if(!InpDebug) return;
   Print("[PULSAR 11.0.7] ", msg);
}

// ======================================================================
//  INDICATOR HELPERS
// ======================================================================

// --- JMA-like baseline (LWMA proxy) ---
double GetBaseline(int shift)
{
      if(g_hBaseline == INVALID_HANDLE)
         return 0.0;
   
      double buf[];
      if(CopyBuffer(g_hBaseline, 0, shift, 1, buf) < 1)
         return 0.0;
   
      return buf[0];
}

bool TrendUp(int shift)
{
   double price = iClose(_Symbol, PERIOD_CURRENT, shift);
   double base  = GetBaseline(shift);
   return (price > base);
}

bool TrendDown(int shift)
{
   double price = iClose(_Symbol, PERIOD_CURRENT, shift);
   double base  = GetBaseline(shift);
   return (price < base);
}

// --- CCI ---
double GetCCI(int shift)
{
   if(g_hCCI == INVALID_HANDLE)
      return 0.0;

   double buf[];
   if(CopyBuffer(g_hCCI, 0, shift, 1, buf) < 1)
      return 0.0;

   return buf[0];
}

// --- ATR ---
double GetATR(int shift)
{
   if(g_hATR == INVALID_HANDLE)
      return 0.0;

   double buf[];
   if(CopyBuffer(g_hATR, 0, shift, 1, buf) < 1)
      return 0.0;

   return buf[0];
}

// --- AO ---
double GetAO(int shift)
{
   if(!InpUseAO_Filter)
      return 0.0;

   if(g_hAO == INVALID_HANDLE)
      return 0.0;

   double buf[];
   if(CopyBuffer(g_hAO, 0, shift, 1, buf) < 1)
      return 0.0;

   return buf[0];
}

bool AO_Long()
{
   if(!InpUseAO_Filter) return true;
   return (GetAO(1) > 0.0);
}

bool AO_Short()
{
   if(!InpUseAO_Filter) return true;
   return (GetAO(1) < 0.0);
}

// --- Chop filter (фильтр флэта по отклонению от baseline в ATR) ---
bool NoChopZone()
{
    double atr = GetATR(1);
    if(atr <= 0.0)
        return true; // если ATR нет, не фильтруем

    double baseline = GetBaseline(1);
    double price    = iClose(_Symbol, PERIOD_CURRENT, 1);

    double dist = MathAbs(price - baseline);

    if(dist < atr * InpChop_ATR_Filter)
        return false;   // флэт (chop zone)

    return true;        // можно торговать
}


// ======================================================================
//  INIT / DEINIT
// ======================================================================

int OnInit()
{
   g_hCCI = iCCI(_Symbol, PERIOD_CURRENT, InpCCI_Period, PRICE_TYPICAL);
   if(g_hCCI == INVALID_HANDLE)
   {
      Print("CCI init failed");
      return INIT_FAILED;
   }

   g_hATR = iATR(_Symbol, PERIOD_CURRENT, InpATR_Period);
   if(g_hATR == INVALID_HANDLE)
   {
      Print("ATR init failed");
      return INIT_FAILED;
   }

   if(InpUseAO_Filter)
   {
      g_hAO = iAO(_Symbol, PERIOD_CURRENT);
      if(g_hAO == INVALID_HANDLE)
      {
         Print("AO init failed");
         return INIT_FAILED;
      }
   }
   
   g_hBaseline = iMA(_Symbol, PERIOD_CURRENT,
                  InpJMA_Length,
                  0,
                  MODE_LWMA,
                  PRICE_CLOSE);

   if(g_hBaseline == INVALID_HANDLE)
   {
      Print("Baseline MA init failed");
      return INIT_FAILED;
   }

   g_lastBarTime = 0;
   DPrint("Init OK, version 11.0.7");

   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   // ничего особого, MT5 сам чистит индикаторы
}

// ======================================================================
//  ENTRY CONDITIONS (SIGNALS)
// ======================================================================

bool BuySignal()
{
   if(!TrendUp(1))      return false;
   if( GetCCI(1) <= 0 ) return false;
   if(!AO_Long())       return false;
   if(!NoChopZone())    return false;
   return true;
}

bool SellSignal()
{
   if(!TrendDown(1))    return false;
   if( GetCCI(1) >= 0 ) return false;
   if(!AO_Short())      return false;
   if(!NoChopZone())    return false;
   return true;
}

// ======================================================================
//  MARK 11.0.8 — CFD-SAFE EXECUTION LAYER
// ======================================================================

bool ModifyPosition(double new_sl, double new_tp)
{
    if(!PositionSelect(_Symbol))
        return false;

    ulong  ticket = PositionGetInteger(POSITION_TICKET);
    long   type   = PositionGetInteger(POSITION_TYPE);
    double open   = PositionGetDouble(POSITION_PRICE_OPEN);
    double sl_old = PositionGetDouble(POSITION_SL);
    double tp_old = PositionGetDouble(POSITION_TP);

    // Если SL/TP не меняются — не трогаем
    if(MathAbs(new_sl - sl_old) < (_Point/2.0) &&
       MathAbs(new_tp - tp_old) < (_Point/2.0))
       return true; // нет смысла слать MODIFY

    // Реальный минимальный шаг стопов
    double stopPts   = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
    double freezePts = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL);
    double minDist   = MathMax(stopPts, freezePts) * _Point;

    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

    // --- CFD-safe нормализация ---
    if(type == POSITION_TYPE_BUY)
    {
        // SL должен быть ниже Bid - minDist
        double minSL = bid - minDist;
        if(new_sl > minSL) new_sl = minSL;
    }
    else
    {
        double minSL = ask + minDist;
        if(new_sl < minSL) new_sl = minSL;
    }

    // TP проверяем только на корректность стороны
    if(type == POSITION_TYPE_BUY)
    {
        double minTP = ask + minDist;
        if(new_tp < minTP) new_tp = minTP;
    }
    else
    {
        double minTP = bid - minDist;
        if(new_tp > minTP) new_tp = minTP;
    }

    // Если SL после нормализации стал нелегальным, не модифицируем
    if(type == POSITION_TYPE_BUY && new_sl >= open)
        return false;

    if(type == POSITION_TYPE_SELL && new_sl <= open)
        return false;

    // --- Запрос MODIFY ---
    MqlTradeRequest req;
    MqlTradeResult  res;
    ZeroMemory(req);
    ZeroMemory(res);

    req.action   = TRADE_ACTION_MODIFY;
    req.position = ticket;
    req.symbol   = _Symbol;
    req.sl       = new_sl;
    req.tp       = new_tp;
    req.magic    = InpMagic;

    bool ok = OrderSend(req, res);

    // Если сервер прислал 10013 — просто пропускаем до следующего бара
    if(!ok || (res.retcode != TRADE_RETCODE_DONE &&
               res.retcode != TRADE_RETCODE_PLACED))
    {
        if(InpDebug)
           Print("⚠️ MODIFY skipped retcode=", res.retcode,
                 " sl=", new_sl, " tp=", new_tp);
        return false;
    }

    return true;
}

// ======================================================================
//  BREAK-EVEN (BAR-BASED)
// ======================================================================

bool MoveToBE()
{
    if(!PositionSelect(_Symbol))
        return false;

    long type  = PositionGetInteger(POSITION_TYPE);
    double open = PositionGetDouble(POSITION_PRICE_OPEN);
    double tp   = PositionGetDouble(POSITION_TP);

    double stop = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
    double freeze = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL) * _Point;
    double minDist = MathMax(stop, freeze);

    double be = (type == POSITION_TYPE_BUY ? open + minDist
                                           : open - minDist);

    return ModifyPosition(be, tp);
}

// ======================================================================
//  ATR TRAILING (BAR-BASED)
// ======================================================================

bool ApplyATRTrailing(double atr)
{
    if(!PositionSelect(_Symbol))
        return false;

    long type  = PositionGetInteger(POSITION_TYPE);
    double tp  = PositionGetDouble(POSITION_TP);
    double sl_old = PositionGetDouble(POSITION_SL);

    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

    double new_sl;

    if(type == POSITION_TYPE_BUY)
    {
        new_sl = bid - atr * InpATR_Trail_Mult;

        // trailing только если SL подтягивается вверх
        if(new_sl <= sl_old) return true;
    }
    else
    {
        new_sl = ask + atr * InpATR_Trail_Mult;

        if(new_sl >= sl_old) return true;
    }

    return ModifyPosition(new_sl, tp);
}


// ======================================================================
//  POSITION MANAGEMENT — MARK 11.0.8 (BAR-BASED)
// ======================================================================

void ManageOpenPosition()
{
    if(!PositionSelect(_Symbol))
        return;

    // Управляем позицией только на новом баре
    if(!IsNewBar())
        return;

    double atr = GetATR(1);
    if(atr <= 0.0)
        return;

    long   type = PositionGetInteger(POSITION_TYPE);
    double open = PositionGetDouble(POSITION_PRICE_OPEN);
    double sl   = PositionGetDouble(POSITION_SL);

    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

    // --- BREAK-EVEN ---
    if(InpATR_BE_Mult > 0)
    {
        if(type == POSITION_TYPE_BUY)
        {
            if(bid - open >= atr * InpATR_BE_Mult && sl < open)
                MoveToBE();
        }
        else
        {
            if(open - ask >= atr * InpATR_BE_Mult && sl > open)
                MoveToBE();
        }
    }

    // --- ATR TRAILING ---
    if(InpATR_Trail_Mult > 0)
        ApplyATRTrailing(atr);
}


// ======================================================================
//  ORDER OPEN HELPERS
// ======================================================================

bool OpenBuy()
{
   double atr = GetATR(1);
   if(atr <= 0.0) return false;

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

   double sl  = ask - atr * InpATR_SL_Mult;
   double tp  = ask + atr * InpATR_SL_Mult;

   MqlTradeRequest  req;
   MqlTradeResult   res;
   ZeroMemory(req);
   ZeroMemory(res);

   req.action   = TRADE_ACTION_DEAL;
   req.symbol   = _Symbol;
   req.type     = ORDER_TYPE_BUY;
   req.price    = ask;
   req.volume   = InpLot;
   req.sl       = sl;
   req.tp       = tp;
   req.deviation= 20;
   req.magic    = InpMagic;

   bool ok = OrderSend(req, res);
   if(!ok || (res.retcode != TRADE_RETCODE_DONE && res.retcode != TRADE_RETCODE_PLACED))
   {
      Print("❌ BUY FAILED: retcode=", res.retcode);
      return false;
   }

   DPrint("BUY opened, price=" + DoubleToString(ask,_Digits));
   return true;
}

bool OpenSell()
{
   double atr = GetATR(1);
   if(atr <= 0.0) return false;

   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   double sl  = bid + atr * InpATR_SL_Mult;
   double tp  = bid - atr * InpATR_SL_Mult;

   MqlTradeRequest  req;
   MqlTradeResult   res;
   ZeroMemory(req);
   ZeroMemory(res);

   req.action   = TRADE_ACTION_DEAL;
   req.symbol   = _Symbol;
   req.type     = ORDER_TYPE_SELL;
   req.price    = bid;
   req.volume   = InpLot;
   req.sl       = sl;
   req.tp       = tp;
   req.deviation= 20;
   req.magic    = InpMagic;

   bool ok = OrderSend(req, res);
   if(!ok || (res.retcode != TRADE_RETCODE_DONE && res.retcode != TRADE_RETCODE_PLACED))
   {
      Print("❌ SELL FAILED: retcode=", res.retcode);
      return false;
   }

   DPrint("SELL opened, price=" + DoubleToString(bid,_Digits));
   return true;
}


// ======================================================================
//  ONTICK — MARK 11.0.8
// ======================================================================

void OnTick()
{
    // Если есть позиция → управляем (только раз на бар)
    if(PositionSelect(_Symbol))
    {
        ManageOpenPosition();
        return;
    }

    // Нет позиции → проверяем входы только на новом баре
    if(!IsNewBar())
        return;

    if(BuySignal())
        OpenBuy();
    else
    if(SellSignal())
        OpenSell();
}