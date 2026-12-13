// GHOST SMC XAUUSD EA v0.1 | research prototype
// No live trading. Demo and Strategy Tester only, orders OFF by default.
#property strict
#property version "0.10"
#include <Trade/Trade.mqh>

input bool InpEnableDemoOrders = false;  // Opt in after inspecting code and testing
input ENUM_TIMEFRAMES InpTF = PERIOD_M5;
input int InpLiquidityLookback = 20;
input int InpStructureLookback = 5;
input int InpConfirmBars = 5;
input bool InpRequireFVG = true;
input double InpRiskPercent = 0.35;
input double InpRewardRisk = 2.0;
input int InpSLBufferPoints = 30;
input int InpMaxSpreadPoints = 80;
input long InpMagic = 60261213;
input bool InpLogSignals = true;

CTrade trade;
datetime lastBar = 0;
int pendingDirection = 0; // 1 bullish after sell-side sweep, -1 bearish after buy-side sweep
int barsWaiting = 0;
double sweepExtreme = 0;
double structureLevel = 0;

void ResetPending()
{
   pendingDirection=0;
   barsWaiting=0;
   sweepExtreme=0;
   structureLevel=0;
}

bool HasPosition()
{
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket>0 && PositionGetString(POSITION_SYMBOL)==_Symbol
         && PositionGetInteger(POSITION_MAGIC)==InpMagic)
         return true;
   }
   return false;
}

double Highest(const MqlRates &r[],int first,int count)
{
   double value=-DBL_MAX;
   for(int i=first;i<first+count;i++) value=MathMax(value,r[i].high);
   return value;
}
double Lowest(const MqlRates &r[],int first,int count)
{
   double value=DBL_MAX;
   for(int i=first;i<first+count;i++) value=MathMin(value,r[i].low);
   return value;
}

bool BullishFVG(const MqlRates &r[])
{
   // Three fully closed bars: oldest [3], newest [1].
   return r[1].low > r[3].high;
}
bool BearishFVG(const MqlRates &r[])
{
   return r[1].high < r[3].low;
}

double RiskVolume(ENUM_ORDER_TYPE type,double entry,double stop)
{
   double equity=AccountInfoDouble(ACCOUNT_EQUITY);
   double riskCash=equity*InpRiskPercent/100.0;
   double lossPerLot=0;
   double p=0;
   if(!OrderCalcProfit(type,_Symbol,1.0,entry,stop,p)) return 0;
   lossPerLot=MathAbs(p);
   if(lossPerLot<=0) return 0;
   double raw=riskCash/lossPerLot;
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   double minVol=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double maxVol=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   if(step<=0 || raw<minVol) return 0; // never round UP above allocated risk
   double lots=MathFloor(raw/step)*step;
   lots=MathMin(lots,maxVol);
   lots=NormalizeDouble(lots,8);
   return (lots>=minVol ? lots : 0);
}

bool AllowOrders()
{
   if(!InpEnableDemoOrders) return false;
   bool tester=(bool)MQLInfoInteger(MQL_TESTER);
   ENUM_ACCOUNT_TRADE_MODE mode=(ENUM_ACCOUNT_TRADE_MODE)AccountInfoInteger(ACCOUNT_TRADE_MODE);
   return tester || mode==ACCOUNT_TRADE_MODE_DEMO;
}

void PlaceTrade(int direction,double extreme)
{
   if(HasPosition()) return;
   if(!AllowOrders())
   {
      Print("GHOST SMC: signal observed; orders disabled (demo/test only). Direction=",direction);
      return;
   }
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick)) return;
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   if(point<=0) return;
   if((tick.ask-tick.bid)/point>InpMaxSpreadPoints) return;
   ENUM_ORDER_TYPE type=(direction==1?ORDER_TYPE_BUY:ORDER_TYPE_SELL);
   double entry=(direction==1?tick.ask:tick.bid);
   double sl=(direction==1?extreme-InpSLBufferPoints*point:extreme+InpSLBufferPoints*point);
   if((direction==1 && sl>=entry)||(direction==-1 && sl<=entry)) return;
   double dist=MathAbs(entry-sl);
   double stops=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)*point;
   if(dist<=stops) return;
   double tp=(direction==1?entry+InpRewardRisk*dist:entry-InpRewardRisk*dist);
   int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   sl=NormalizeDouble(sl,digits);tp=NormalizeDouble(tp,digits);
   double lots=RiskVolume(type,entry,sl);
   if(lots<=0) { Print("GHOST SMC: volume too small for risk cap.");return; }
   bool sent= (direction==1 ? trade.Buy(lots,_Symbol,0,sl,tp,"SMC bull")
                            : trade.Sell(lots,_Symbol,0,sl,tp,"SMC bear"));
   if(!sent) Print("GHOST SMC order error: ",trade.ResultRetcodeDescription());
}

int OnInit()
{
   if(StringFind(_Symbol,"XAUUSD")<0)
   {
      Print("GHOST SMC v0.1 only supports XAUUSD symbols.");
      return INIT_FAILED;
   }
   if(InpLiquidityLookback<5 || InpStructureLookback<2 || InpConfirmBars<1
      || InpRiskPercent<=0 || InpRiskPercent>1 || InpRewardRisk<=0
      || InpSLBufferPoints<0 || InpMaxSpreadPoints<=0)
      return INIT_PARAMETERS_INCORRECT;
   trade.SetExpertMagicNumber(InpMagic);
   trade.SetTypeFillingBySymbol(_Symbol);
   Print("GHOST SMC initialized. Order opt-in=",InpEnableDemoOrders,
         ". Live accounts are always blocked.");
   return INIT_SUCCEEDED;
}

void OnTick()
{
   datetime bar=iTime(_Symbol,InpTF,0);
   if(bar==0 || bar==lastBar) return;
   lastBar=bar;

   int need=MathMax(InpLiquidityLookback,InpStructureLookback)+5;
   MqlRates r[];
   ArraySetAsSeries(r,true);
   if(CopyRates(_Symbol,InpTF,0,need,r)<need) return;

   // Confirm a prior sweep on FOLLOWING bars only to prevent lookahead.
   if(pendingDirection!=0)
   {
      barsWaiting++;
      bool confirmed=(pendingDirection==1 ? r[1].close>structureLevel
                                             : r[1].close<structureLevel);
      bool gapOK=(!InpRequireFVG ||
                  (pendingDirection==1 ? BullishFVG(r):BearishFVG(r)));
      if(confirmed && gapOK)
      {
         if(InpLogSignals) Print("GHOST SMC confirmed: direction=",pendingDirection,
                                  " close=",r[1].close);
         PlaceTrade(pendingDirection,sweepExtreme);
         ResetPending();
         return;
      }
      if(barsWaiting>=InpConfirmBars) ResetPending();
      else return;
   }

   // Detect wick through historical liquidity level then rejection on CLOSED candle.
   double priorHigh=Highest(r,2,InpLiquidityLookback);
   double priorLow=Lowest(r,2,InpLiquidityLookback);
   bool buySideSweep=r[1].high>priorHigh && r[1].close<priorHigh;
   bool sellSideSweep=r[1].low<priorLow && r[1].close>priorLow;
   if(buySideSweep == sellSideSweep) return; // ambiguous double sweep or none

   if(buySideSweep)
   {
      pendingDirection=-1;
      sweepExtreme=r[1].high;
      structureLevel=Lowest(r,2,InpStructureLookback);
   }
   else
   {
      pendingDirection=1;
      sweepExtreme=r[1].low;
      structureLevel=Highest(r,2,InpStructureLookback);
   }
   barsWaiting=0;
   if(InpLogSignals) Print("GHOST SMC sweep detected: direction=",pendingDirection,
                            " structure level=",structureLevel);
}
