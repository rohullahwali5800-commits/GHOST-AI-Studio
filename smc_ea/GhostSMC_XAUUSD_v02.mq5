// GHOST SMC XAUUSD v0.2: DEMO/TESTER ONLY. No live-account orders.
// Signal definition: closed-bar liquidity sweep -> structure break -> optional FVG.
#property strict
#property version "0.20"
#include <Trade/Trade.mqh>

input bool InpEnableDemoOrders = false;
input ENUM_TIMEFRAMES InpTF = PERIOD_M5;
input int InpLiquidityLookback = 20;
input int InpStructureLookback = 5;
input int InpConfirmBars = 5;
input bool InpRequireFVG = true;
input double InpRiskPercent = 0.35;
input double InpDailyEquityLossLimit = 1.50;
input double InpRewardRisk = 2.0;
input int InpSLBufferPoints = 30;
input int InpMaxSpreadPoints = 80;
input int InpSessionStartHour = 14;  // broker server hour, not Stockholm!
input int InpSessionEndHour = 19;    // end exclusive; if equal, full day
input long InpMagic = 60261213;

CTrade trade;
datetime lastBar=0;
int pending=0, barsWaited=0;
double sweepExtreme=0.0, structureLevel=0.0;
double startEquity=0.0;
string dailyKey="";
int currentDay=-1;

void ResetSignal()
{
   pending=0; barsWaited=0; sweepExtreme=0; structureLevel=0;
}

bool DemoOrTester()
{
   if((bool)MQLInfoInteger(MQL_TESTER)) return true;
   return ((ENUM_ACCOUNT_TRADE_MODE)AccountInfoInteger(ACCOUNT_TRADE_MODE)
           == ACCOUNT_TRADE_MODE_DEMO);
}

void RefreshDailyGuard()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(),dt);
   int day=dt.year*10000+dt.mon*100+dt.day;
   if(day==currentDay) return;
   currentDay=day;
   // Terminal global variable persists restart on the same terminal.
   dailyKey="GhostSMC.daily."+IntegerToString((long)AccountInfoInteger(ACCOUNT_LOGIN))
        +"."+IntegerToString(day);
   if(GlobalVariableCheck(dailyKey)) startEquity=GlobalVariableGet(dailyKey);
   else
   {
      startEquity=AccountInfoDouble(ACCOUNT_EQUITY);
      GlobalVariableSet(dailyKey,startEquity);
   }
   Print("GHOST daily reference equity=",DoubleToString(startEquity,2));
}

bool RiskGuard()
{
   RefreshDailyGuard();
   if(startEquity<=0) return false;
   double current=AccountInfoDouble(ACCOUNT_EQUITY);
   return current>startEquity*(1.0-InpDailyEquityLossLimit/100.0);
}

bool InSession()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(),dt);
   if(InpSessionStartHour==InpSessionEndHour) return true;
   if(InpSessionStartHour<InpSessionEndHour)
      return dt.hour>=InpSessionStartHour && dt.hour<InpSessionEndHour;
   return dt.hour>=InpSessionStartHour || dt.hour<InpSessionEndHour;
}

bool HasAnySymbolPosition()
{
   // Avoid conflicting with other EAs or manual positions on the same symbol.
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket>0 && PositionGetString(POSITION_SYMBOL)==_Symbol) return true;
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
   return r[1].low>r[3].high;
}
bool BearishFVG(const MqlRates &r[])
{
   return r[1].high<r[3].low;
}

double RiskVolume(ENUM_ORDER_TYPE type,double entry,double sl)
{
   double riskCash=AccountInfoDouble(ACCOUNT_EQUITY)*InpRiskPercent/100.0;
   double oneLotResult=0;
   if(!OrderCalcProfit(type,_Symbol,1.0,entry,sl,oneLotResult)) return 0;
   double lossPerLot=MathAbs(oneLotResult);
   if(lossPerLot<=0) return 0;
   // Deliberate 10% buffer for fees/slippage uncertainty; not a hard loss cap.
   double raw=(riskCash*0.90)/lossPerLot;
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   double minimum=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double maximum=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   if(step<=0 || minimum<=0 || maximum<minimum || raw<minimum) return 0;
   double lots=NormalizeDouble(MathMin(maximum,MathFloor(raw/step)*step),8);
   return lots>=minimum?lots:0;
}

void ConsiderOrder(int direction,double extreme)
{
   if(HasAnySymbolPosition()) { Print("GHOST reject: another symbol position"); return; }
   if(!RiskGuard()) { Print("GHOST reject: daily loss guard"); return; }
   if(!InSession()) { Print("GHOST reject: outside server-hour session"); return; }
   if(!InpEnableDemoOrders || !DemoOrTester())
   {
      Print("GHOST signal only. Demo/test orders disabled or live account blocked.");
      return;
   }
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick)) return;
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   if(point<=0 || tick.ask<=tick.bid || tick.bid<=0) return;
   if((tick.ask-tick.bid)/point>InpMaxSpreadPoints)
   { Print("GHOST reject: excessive spread"); return; }
   ENUM_ORDER_TYPE type=direction==1?ORDER_TYPE_BUY:ORDER_TYPE_SELL;
   double entry=direction==1?tick.ask:tick.bid;
   double sl=direction==1?extreme-InpSLBufferPoints*point
                         :extreme+InpSLBufferPoints*point;
   if((direction==1 && sl>=entry)||(direction==-1 && sl<=entry)) return;
   double distance=MathAbs(entry-sl);
   double requiredStop=(double)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)*point;
   if(distance<=requiredStop) { Print("GHOST reject: broker stop distance"); return; }
   double tp=direction==1?entry+InpRewardRisk*distance:entry-InpRewardRisk*distance;
   int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   sl=NormalizeDouble(sl,digits);
   tp=NormalizeDouble(tp,digits);
   double lots=RiskVolume(type,entry,sl);
   if(lots<=0) { Print("GHOST reject: min lot breaches risk budget"); return; }
   double margin=0;
   if(!OrderCalcMargin(type,_Symbol,lots,entry,margin) ||
       margin>AccountInfoDouble(ACCOUNT_MARGIN_FREE))
   { Print("GHOST reject: margin"); return; }
   bool submitted=(direction==1
                   ?trade.Buy(lots,_Symbol,0,sl,tp,"GhostSMC buy")
                   :trade.Sell(lots,_Symbol,0,sl,tp,"GhostSMC sell"));
   uint code=trade.ResultRetcode();
   if(!submitted || (code!=TRADE_RETCODE_DONE && code!=TRADE_RETCODE_DONE_PARTIAL))
      Print("GHOST order failed: ",code," ",trade.ResultRetcodeDescription());
   else Print("GHOST executed demo/test order ticket=",trade.ResultOrder());
}

int OnInit()
{
   if(StringFind(_Symbol,"XAUUSD")<0) return INIT_FAILED;
   if(InpLiquidityLookback<5 || InpStructureLookback<2 || InpConfirmBars<1
      || InpRiskPercent<=0 || InpRiskPercent>1.0
      || InpDailyEquityLossLimit<=0 || InpDailyEquityLossLimit>5
      || InpRewardRisk<=0 || InpSLBufferPoints<0 || InpMaxSpreadPoints<=0
      || InpSessionStartHour<0 || InpSessionStartHour>23
      || InpSessionEndHour<0 || InpSessionEndHour>23)
      return INIT_PARAMETERS_INCORRECT;
   trade.SetExpertMagicNumber(InpMagic);
   trade.SetTypeFillingBySymbol(_Symbol);
   trade.SetDeviationInPoints(30);
   RefreshDailyGuard();
   Print("GHOST SMC v0.2: live orders blocked; demo enable=",InpEnableDemoOrders);
   return INIT_SUCCEEDED;
}

void OnTick()
{
   datetime bar=iTime(_Symbol,InpTF,0);
   if(bar==0 || bar==lastBar) return;
   lastBar=bar;
   RefreshDailyGuard();

   int need=MathMax(InpLiquidityLookback,InpStructureLookback)+5;
   MqlRates r[];
   ArraySetAsSeries(r,true);
   if(CopyRates(_Symbol,InpTF,0,need,r)<need) return;

   // Confirm only on bars AFTER the sweep to avoid using future data.
   if(pending!=0)
   {
      barsWaited++;
      bool confirmed=pending==1?r[1].close>structureLevel:r[1].close<structureLevel;
      bool fvgOk=!InpRequireFVG || (pending==1?BullishFVG(r):BearishFVG(r));
      if(confirmed && fvgOk)
      {
         Print("GHOST confirmed ",pending," ",TimeToString(r[1].time));
         ConsiderOrder(pending,sweepExtreme);
         ResetSignal();
         return;
      }
      if(barsWaited>=InpConfirmBars) ResetSignal();
      else return;
   }

   double priorHigh=Highest(r,2,InpLiquidityLookback);
   double priorLow=Lowest(r,2,InpLiquidityLookback);
   bool buySide=r[1].high>priorHigh && r[1].close<priorHigh;
   bool sellSide=r[1].low<priorLow && r[1].close>priorLow;
   if(buySide==sellSide) return;

   if(buySide)
   {
      pending=-1;
      sweepExtreme=r[1].high;
      structureLevel=Lowest(r,2,InpStructureLookback);
   }
   else
   {
      pending=1;
      sweepExtreme=r[1].low;
      structureLevel=Highest(r,2,InpStructureLookback);
   }
   barsWaited=0;
   Print("GHOST swept liquidity; waiting for structure break. direction=",pending);
}
