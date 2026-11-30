# Lot Size Calculator (goldt)

Flutter app for Windows and Android that tells you how many lots to open on **gold (XAUUSD)** and **forex currency pairs** (majors and crosses, e.g. EURUSD, USDJPY, GBPJPY, EURGBP).

## How it works

Pick a symbol, enter **entry price**, **stop loss** and (optionally) **take profit**, then pick a sizing mode:

| Mode | Lots = |
|------|--------|
| Risk $ | max loss ÷ (\|entry − SL\| × contract × quote→USD) |
| Risk % | (balance × % ÷ 100) ÷ (\|entry − SL\| × contract × quote→USD) |
| Profit $ | target profit ÷ (\|TP − entry\| × contract × quote→USD) |

- Contract size: XAUUSD = 100 oz, forex = 100,000 units (editable in Settings).
- quote→USD: pairs ending in USD = 1; pairs starting with USD (USDJPY…) = 1 ÷ price; cross pairs ask for one extra rate (e.g. GBPUSD for EURGBP, USDJPY for EURJPY).
- Account currency is USD. Lots are rounded **down** to 0.01. BUY/SELL is detected from the stop-loss side.
- Shows SL/TP in pips, pip value per lot, loss at SL, profit at TP and risk:reward.

Examples: XAUUSD 2650 / SL 2645, risk $100 → **0.20 lots**. EURUSD 1.1000 / SL 1.0950, risk $100 → **0.20 lots**.

## Downloads

Every push to `main` runs GitHub Actions, which builds `goldt.apk` (Android) and `goldt-windows.zip` (Windows, unzip and run `goldt.exe`) and attaches them to a release on the [Releases page](../../releases).

## Build locally

```
flutter test
flutter build windows --release   # build/windows/x64/runner/Release/goldt.exe
flutter build apk --release       # needs the Android SDK
```
