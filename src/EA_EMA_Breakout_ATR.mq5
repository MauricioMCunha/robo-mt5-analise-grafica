//+------------------------------------------------------------------+
//|                                                EA_EMA_Breakout_ATR.mq5 |
//| Projeto: Robô MT5 - Análise Gráfica                             |
//+------------------------------------------------------------------+
#property strict
#property version   "1.10"
#property description "EA v1.1: EMA + Breakout + ATR + Risk + Daily Loss"

#include <Trade/Trade.mqh>

CTrade trade;

input int      EMA_Fast_Period   = 20;
input int      EMA_Slow_Period   = 50;
input int      ATR_Period        = 14;
input int      Breakout_Bars     = 20;
input double   ATR_Min_Filter    = 0.0;
input double   SL_ATR_Mult       = 1.5;
input double   TP_ATR_Mult       = 2.0;
input bool     Use_Risk_Percent  = true;
input double   Risk_Per_Trade_Pct = 1.0;
input double   Fixed_Lot         = 0.10;
input bool     Use_Daily_Loss_Limit = true;
input double   Max_Daily_Loss_Pct = 3.0;
input long     MagicNumber       = 20260303;

int hEmaFast = INVALID_HANDLE;
int hEmaSlow = INVALID_HANDLE;
int hAtr     = INVALID_HANDLE;

//+------------------------------------------------------------------+
int OnInit()
{
   hEmaFast = iMA(_Symbol, _Period, EMA_Fast_Period, 0, MODE_EMA, PRICE_CLOSE);
   hEmaSlow = iMA(_Symbol, _Period, EMA_Slow_Period, 0, MODE_EMA, PRICE_CLOSE);
   hAtr     = iATR(_Symbol, _Period, ATR_Period);

   if(hEmaFast == INVALID_HANDLE || hEmaSlow == INVALID_HANDLE || hAtr == INVALID_HANDLE)
   {
      Print("Erro ao criar indicadores.");
      return(INIT_FAILED);
   }

   trade.SetExpertMagicNumber(MagicNumber);
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   if(hEmaFast != INVALID_HANDLE) IndicatorRelease(hEmaFast);
   if(hEmaSlow != INVALID_HANDLE) IndicatorRelease(hEmaSlow);
   if(hAtr     != INVALID_HANDLE) IndicatorRelease(hAtr);
}

//+------------------------------------------------------------------+
bool HasOpenPosition()
{
   if(!PositionSelect(_Symbol))
      return false;

   long posMagic = (long)PositionGetInteger(POSITION_MAGIC);
   return (posMagic == MagicNumber);
}

//+------------------------------------------------------------------+
double GetHighestHigh(const int bars)
{
   double highest = -DBL_MAX;
   for(int i = 1; i <= bars; i++)
   {
      double h = iHigh(_Symbol, _Period, i);
      if(h > highest) highest = h;
   }
   return highest;
}

//+------------------------------------------------------------------+
double GetLowestLow(const int bars)
{
   double lowest = DBL_MAX;
   for(int i = 1; i <= bars; i++)
   {
      double l = iLow(_Symbol, _Period, i);
      if(l < lowest) lowest = l;
   }
   return lowest;
}

//+------------------------------------------------------------------+
datetime GetStartOfDay()
{
   MqlDateTime t;
   TimeToStruct(TimeCurrent(), t);
   t.hour = 0;
   t.min  = 0;
   t.sec  = 0;
   return StructToTime(t);
}

//+------------------------------------------------------------------+
double GetTodayRealizedPnL()
{
   datetime dayStart = GetStartOfDay();
   datetime nowTime  = TimeCurrent();
   if(!HistorySelect(dayStart, nowTime))
      return 0.0;

   double pnl = 0.0;
   int deals = (int)HistoryDealsTotal();
   for(int i = 0; i < deals; i++)
   {
      ulong dealTicket = HistoryDealGetTicket(i);
      if(dealTicket == 0) continue;

      long magic = HistoryDealGetInteger(dealTicket, DEAL_MAGIC);
      if(magic != MagicNumber) continue;

      string symbol = HistoryDealGetString(dealTicket, DEAL_SYMBOL);
      if(symbol != _Symbol) continue;

      long entry = HistoryDealGetInteger(dealTicket, DEAL_ENTRY);
      if(entry != DEAL_ENTRY_OUT) continue;

      double profit     = HistoryDealGetDouble(dealTicket, DEAL_PROFIT);
      double swap       = HistoryDealGetDouble(dealTicket, DEAL_SWAP);
      double commission = HistoryDealGetDouble(dealTicket, DEAL_COMMISSION);
      pnl += (profit + swap + commission);
   }

   return pnl;
}

//+------------------------------------------------------------------+
bool DailyLossLimitReached()
{
   if(!Use_Daily_Loss_Limit || Max_Daily_Loss_Pct <= 0.0)
      return false;

   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   if(balance <= 0.0)
      return false;

   double lossLimitValue = balance * (Max_Daily_Loss_Pct / 100.0);
   double todayPnl       = GetTodayRealizedPnL();

   return (todayPnl <= -lossLimitValue);
}

//+------------------------------------------------------------------+
double NormalizeVolume(const double volumeRaw)
{
   double minLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);

   if(lotStep <= 0.0) lotStep = minLot;
   if(lotStep <= 0.0) lotStep = 0.01;

   double volume = MathMax(minLot, MathMin(maxLot, volumeRaw));
   volume = MathFloor(volume / lotStep) * lotStep;
   volume = NormalizeDouble(volume, 2);

   if(volume < minLot)
      volume = minLot;

   return volume;
}

//+------------------------------------------------------------------+
double CalculateLotByRisk(const double entryPrice, const double stopPrice)
{
   if(!Use_Risk_Percent || Risk_Per_Trade_Pct <= 0.0)
      return NormalizeVolume(Fixed_Lot);

   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   if(balance <= 0.0)
      return NormalizeVolume(Fixed_Lot);

   double riskValue = balance * (Risk_Per_Trade_Pct / 100.0);
   double stopDistance = MathAbs(entryPrice - stopPrice);
   if(stopDistance <= 0.0)
      return NormalizeVolume(Fixed_Lot);

   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   if(tickValue <= 0.0)
      tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);

   if(tickSize <= 0.0 || tickValue <= 0.0)
      return NormalizeVolume(Fixed_Lot);

   double moneyLossPerLot = (stopDistance / tickSize) * tickValue;
   if(moneyLossPerLot <= 0.0)
      return NormalizeVolume(Fixed_Lot);

   double lots = riskValue / moneyLossPerLot;
   return NormalizeVolume(lots);
}

//+------------------------------------------------------------------+
void OnTick()
{
   static datetime lastBarTime = 0;
   datetime barTime = iTime(_Symbol, _Period, 0);

   if(barTime == lastBarTime)
      return;

   lastBarTime = barTime;

   if(HasOpenPosition())
      return;

   if(DailyLossLimitReached())
      return;

   double emaFast[3], emaSlow[3], atr[3];
   if(CopyBuffer(hEmaFast, 0, 0, 3, emaFast) < 3) return;
   if(CopyBuffer(hEmaSlow, 0, 0, 3, emaSlow) < 3) return;
   if(CopyBuffer(hAtr,     0, 0, 3, atr)     < 3) return;

   double atrCurrent = atr[1];
   if(atrCurrent <= ATR_Min_Filter)
      return;

   bool upTrend   = (emaFast[1] > emaSlow[1]);
   bool downTrend = (emaFast[1] < emaSlow[1]);

   double breakoutHigh = GetHighestHigh(Breakout_Bars);
   double breakoutLow  = GetLowestLow(Breakout_Bars);

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(ask <= 0 || bid <= 0) return;

   if(upTrend && iClose(_Symbol, _Period, 1) > breakoutHigh)
   {
      double sl = ask - (SL_ATR_Mult * atrCurrent);
      double tp = ask + (TP_ATR_Mult * atrCurrent);
      double lot = CalculateLotByRisk(ask, sl);
      trade.Buy(lot, _Symbol, ask, sl, tp, "EMA+Breakout+ATR Buy");
   }
   else if(downTrend && iClose(_Symbol, _Period, 1) < breakoutLow)
   {
      double sl = bid + (SL_ATR_Mult * atrCurrent);
      double tp = bid - (TP_ATR_Mult * atrCurrent);
      double lot = CalculateLotByRisk(bid, sl);
      trade.Sell(lot, _Symbol, bid, sl, tp, "EMA+Breakout+ATR Sell");
   }
}
//+------------------------------------------------------------------+
