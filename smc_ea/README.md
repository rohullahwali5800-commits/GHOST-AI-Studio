# GHOST SMC XAUUSD Expert Advisor v0.1

**Research prototype only. Not yet compiled or backtested. Orders are disabled by default; live-account trading is hard-blocked.**

## Scope
- MT5 Expert Advisor (.mq5), XAUUSD only, M5 default.
- Rule-based SMC-inspired baseline, **not an implementation of any proprietary course**.
- Detects a closed-bar liquidity sweep of the previous 20 bars, with candle closing back within the swept range.
- Stores the opposite-side recent structure level (five earlier closed bars by default).
- Within the next five closed bars, seeks close beyond structure and optional three-candle FVG.
- Uses market orders, stop beyond the sweep extreme + buffer and 2R initial take profit.
- Position volume is calculated from Account Equity and OrderCalcProfit. If broker minimum exceeds risk cap, no trade.
- Defaults to 0.35% risk, one EA position per symbol/magic, basic spread and stops-level checks.
- No AI/ML component, no news filter, no session filter, no prop firm enforcement, and no performance claims.

## Critical safety defaults
- `InpEnableDemoOrders = false` keeps it signal-only.
- Orders can only execute when enabled AND account is DEMO or MT5 Strategy Tester.
- Do not use on a funded/live account.
- This is not a guaranteed profitable strategy. No real-money deployment approved.

## Testing checklist
1. Inspect and compile in MetaEditor (not yet done).
2. Fix any compiler errors and review signal logs.
3. Run MT5 Strategy Tester using **real ticks**, variable spread and realistic trading costs. Record drawdown, expectancy in R, trade count, profit factor and exposure.
4. Evaluate years separately. Develop on one period and preserve a later period untouched for out-of-sample testing.
5. Check every signal visually for definitional correctness and false positives.
6. Compare against a no-SMC benchmark and test sensitivity to parameters.
7. Forward test on demo. Do not equate historical backtest results with future performance.

## Caveats
SMC concepts such as order blocks, change of character and institutional intent are not universally defined. The EA uses explicit proxies so they can be independently evaluated. Prices, symbol contract details, spread and fills vary by broker. Position sizing and trade management require broker-specific review. Mac installation of MT5/MetaEditor and Strategy Tester may vary.

## Public sources
- MetaTrader 5 Strategy Tester: https://www.metatrader5.com/en/terminal/help/algotrading/testing
- MQL5 CopyRates: https://www.mql5.com/en/docs/series/copyrates
- MQL5 CTrade class: https://www.mql5.com/en/docs/standardlibrary/tradeclasses/ctrade
