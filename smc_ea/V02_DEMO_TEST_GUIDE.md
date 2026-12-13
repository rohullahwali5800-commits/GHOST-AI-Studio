# GHOST SMC XAUUSD v0.2 (DEMO/TESTER ONLY)

Latest EA: `GhostSMC_XAUUSD_v02.mq5`. Earlier `GhostSMC_XAUUSD.mq5` is an unverified v0.1 reference.

## Status
- Source code committed; **not compiled in MetaEditor** and **not tested in MT5 Strategy Tester**.
- Eight *independent Python unit tests* of simplified sweep/FVG/session/daily-loss decision logic passed. These tests are NOT proof that the MQL5 EA compiles, works correctly or makes money.
- No real XAUUSD market data or trade history has been tested. There are no valid performance metrics.

## Baseline logic
- A fully closed M5 bar sweeps a high/low from the previous 20 closed bars and closes back inside it.
- Within five subsequent closed bars, a candle must close beyond the pre-sweep opposite structure (five earlier bars), with optional three-bar FVG.
- Entry at next live tick after bar closure, SL beyond sweep wick plus points, TP at fixed 2R.
- Signal expires after five bars. No pivot/trend/order-block/ML logic yet.
- Uses broker server-time session (default 14:00–19:00 SERVER TIME, not Sweden time).

## Safety design
- `InpEnableDemoOrders = false` by default (signal-only).
- Every order call blocked on real/live accounts; allowed only on demo accounts or in MT5 tester when opt-in enabled.
- Default 0.35% estimated equity risk with 10% sizing reserve for unmodeled costs.
- 1.5% daily equity decline **blocks new orders**; it DOES NOT close existing positions or cap execution losses.
- Daily starting equity persists via MT5 terminal Global Variables for the same account/terminal. Removing terminal data or changing environment may reset the reference.
- Refuses trades with high spread, invalid SL, insufficient margin or minimum-lot excess.
- Will not trade when any other position exists on XAUUSD symbol.
- Logs signals and rejected trades in the MT5 Experts log.
- IMPORTANT: No guarantee of max loss, 0.35% effective realized risk, or profitability. No news calendar, weekend handling or broker-specific stop validation beyond basic checks.

## Local verification needed
1. Open `GhostSMC_XAUUSD_v02.mq5` in **MetaEditor**, press F7 and fix any MQL5 compiler errors.
2. Run Strategy Tester on XAUUSD/M5 for dates with real tick history. Choose **Every tick based on real ticks** if broker supports it.
3. Review signals candle by candle with visualization. Verify there is no lookahead, and that SL/TP/lot sizes and costs are correct.
4. Save tester report, trade list and Experts log **without credentials/account IDs**, then share for analysis.
5. Out-of-sample and walk-forward tests with variable costs, timezones and spread stress. No optimization on the final holdout set.
6. Only after passing compilation/backtests, enable `InpEnableDemoOrders` on a standalone **demo account** and forward-test.

## Run Python unit tests (optional)
`python3 -m unittest discover -s smc_ea/tests -v`

## Access/Privacy
- No access needed to Mac files, SpotPlayer, passwords or real trading accounts.
- Repository was **public** at last check. Make private before pushing any proprietary rules or broker data.
- MT5 is required to compile/exercise the EA, even if Python tests pass.

## References
- https://www.metatrader5.com/en/terminal/help/algotrading/testing
- https://www.mql5.com/en/docs/trading/ordercalcprofit
- https://www.mql5.com/en/docs/standardlibrary/tradeclasses/ctrade/ctradebuy
