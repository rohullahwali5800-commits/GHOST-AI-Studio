# Research and deployment gate | XAUUSD SMC

## Scope and access required

| Item | Required? | Why |
|---|---|---|
| GitHub write access | Already working | Safe isolated source changes |
| Broker-specific XAUUSD tick history (bid/ask, timestamps) | **Yes for reliable quantitative results** | Real spreads, session effects, trade fills |
| MetaTrader 5 Strategy Tester / MetaEditor (or a remote Windows environment) | **Yes to validate the MQL5 EA** | Compilation, execution, modeling and broker-specific checks |
| Broker instrument specifications | **Yes** | Contract size, tick value, point, minimum stop, commission, timezone |
| Demo account | Later | Forward validation, not needed to write code |
| Live-account password, API key, Mac folders, SpotPlayer | **No** | Not required; do not share |
| Prop-firm EA rules | Before any funded account | Check explicit automation restrictions |

No guarantee of profitability. No automated order placement on live accounts.

## Development priorities

1. Close-bar-only signals; no repainting or future-data leakage.
2. Session-aware liquidity pools: Asia high/low, prior-day high/low, EQH/EQL with volatility-normalized tolerance.
3. Trend and structure: swing BOS/CHoCH as explicit finite-state rules.
4. Displacement and FVG: configurable ATR and candle-body thresholds; age and mitigation filters.
5. Higher timeframe context and optional order blocks as *testable* candidates.
6. Execution: spread, latency/slippage, min lot, stops/freeze, margin and broker timezone.
7. Risk circuit breakers: daily realized + floating loss, max consecutive losses, max positions, news blackout only if source available.
8. Journaling of *all* candidate signals and reasons for rejection.
9. Train ML only if robust baseline survives after costs. Separate time series train/validation/test, embargo between labels and tests; no same-data tuning.
10. Walk-forward validation and stress tests: spread ×2, slippage ×2, shifted sessions, parameter perturbation, Monte Carlo trade ordering.

## Acceptance checklist before even demo orders

- EA compiles without warnings in MetaEditor.
- Visual strategy-tester samples have correct sweeps, structure shifts, FVG and execution.
- Matched benchmark: strategy vs liquidity-sweep-only vs randomized/shuffled-entry controls.
- Uses real-tick mode (where available) and includes commission, variable spread and realistic slippage.
- Out-of-sample results positive after costs across multiple regimes, with enough trades to estimate uncertainty.
- Default `InpEnableDemoOrders = false` until user intentionally changes it in tester/demo.
- Every rejection logged. Trade retcodes examined. Broker contract specs verified.
- Never claim best strategy from training-period performance alone.

## Reproducible data needed (without account credentials)

Preferred: XAUUSD M1 or tick CSV, at least 2022–2026 where legally available, with UTC timestamps, bid and ask, and broker/symbol metadata. MT5 "Every tick based on real ticks" with broker-provided history is preferable to OHLC proxies. If using a CSV export, **do not** export account statements, personal details, credentials or account IDs.

## Security

Repository was **public** at last check. Change visibility to Private before uploading proprietary data. This branch is a draft PR and does not change `main`.

## External reference documentation

- https://www.metatrader5.com/en/terminal/help/algotrading/testing
- https://www.metatrader5.com/en/terminal/help/algotrading/tick_generation
- https://www.mql5.com/en/docs/trading
