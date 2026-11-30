/// Position-size maths for gold (XAUUSD) and forex currency pairs.
///
/// Profit/loss of a trade = lots x contract size x price move, expressed in
/// the pair's QUOTE currency. That amount is converted to the account
/// currency (USD) with [Instrument.quoteToUsd].
library;

import 'dart:math' as math;

enum SizingMode { riskAmount, riskPercent, targetProfit }

class Instrument {
  final String symbol;
  final String base;
  final String quote;
  final double contractSize; // units per 1.00 lot
  final double pipSize;
  final String example; // typical price, used as a hint

  const Instrument(this.symbol, this.base, this.quote, this.contractSize,
      this.pipSize, this.example);

  const Instrument.fx(String base, String quote, String example)
      : this('$base$quote', base, quote, 100000,
            quote == 'JPY' ? 0.01 : 0.0001, example);

  bool get isGold => base == 'XAU';

  /// Decimals to show for a price/distance on this instrument.
  int get digits => (-(math.log(pipSize) / math.ln10)).round() + 1;

  /// Cross pairs (neither side is USD) need a rate to turn the quote
  /// currency into USD. Returns the symbol of that rate, e.g. "GBPUSD" for
  /// EURGBP or "USDJPY" for EURJPY. Null when no extra rate is needed.
  String? get conversionSymbol {
    if (quote == 'USD' || base == 'USD') return null;
    return usdIsBaseFor.contains(quote) ? 'USD$quote' : '${quote}USD';
  }

  /// Value in USD of 1 unit of the quote currency.
  /// [price] is this pair's price (used when USD is the base currency);
  /// [conversionRate] is the price of [conversionSymbol] for cross pairs.
  double quoteToUsd(double price, double? conversionRate) {
    if (quote == 'USD') return 1;
    if (base == 'USD') return 1 / price;
    if (conversionRate == null || conversionRate <= 0) {
      throw CalcError('Enter the current $conversionSymbol rate.');
    }
    return usdIsBaseFor.contains(quote) ? 1 / conversionRate : conversionRate;
  }
}

/// Currencies normally quoted as USD/XXX (USDJPY, USDCHF, USDCAD).
const usdIsBaseFor = {'JPY', 'CHF', 'CAD'};

const instruments = <Instrument>[
  Instrument('XAUUSD', 'XAU', 'USD', 100, 0.1, '2650.50'),
  Instrument.fx('EUR', 'USD', '1.08500'),
  Instrument.fx('GBP', 'USD', '1.27000'),
  Instrument.fx('AUD', 'USD', '0.66000'),
  Instrument.fx('NZD', 'USD', '0.59000'),
  Instrument.fx('USD', 'JPY', '150.000'),
  Instrument.fx('USD', 'CHF', '0.88000'),
  Instrument.fx('USD', 'CAD', '1.38000'),
  Instrument.fx('EUR', 'JPY', '162.000'),
  Instrument.fx('GBP', 'JPY', '190.000'),
  Instrument.fx('AUD', 'JPY', '99.000'),
  Instrument.fx('NZD', 'JPY', '88.000'),
  Instrument.fx('CAD', 'JPY', '108.000'),
  Instrument.fx('CHF', 'JPY', '170.000'),
  Instrument.fx('EUR', 'GBP', '0.85000'),
  Instrument.fx('EUR', 'AUD', '1.64000'),
  Instrument.fx('EUR', 'NZD', '1.80000'),
  Instrument.fx('EUR', 'CHF', '0.94000'),
  Instrument.fx('EUR', 'CAD', '1.50000'),
  Instrument.fx('GBP', 'AUD', '1.93000'),
  Instrument.fx('GBP', 'NZD', '2.12000'),
  Instrument.fx('GBP', 'CHF', '1.12000'),
  Instrument.fx('GBP', 'CAD', '1.76000'),
  Instrument.fx('AUD', 'CAD', '0.91000'),
  Instrument.fx('AUD', 'CHF', '0.58000'),
  Instrument.fx('AUD', 'NZD', '1.09000'),
  Instrument.fx('NZD', 'CAD', '0.82000'),
  Instrument.fx('CAD', 'CHF', '0.64000'),
];

class LotResult {
  final bool isBuy;
  final double rawLots;
  final double lots; // rounded down to the lot step
  final double slDistance; // price distance entry -> SL
  final double? tpDistance; // price distance entry -> TP
  final double slPips;
  final double? tpPips;
  final double pipValuePerLot; // USD value of 1 pip on 1.00 lot
  final double lossAtLots; // $ lost if SL is hit, using rounded lots
  final double? profitAtLots; // $ made if TP is hit, using rounded lots
  final double? riskReward; // reward / risk

  const LotResult({
    required this.isBuy,
    required this.rawLots,
    required this.lots,
    required this.slDistance,
    required this.tpDistance,
    required this.slPips,
    required this.tpPips,
    required this.pipValuePerLot,
    required this.lossAtLots,
    required this.profitAtLots,
    required this.riskReward,
  });
}

class CalcError implements Exception {
  final String message;
  const CalcError(this.message);
  @override
  String toString() => message;
}

/// Rounds [value] down to a multiple of [step] (avoids floating point drift).
double floorToStep(double value, double step) {
  final n = (value / step + 1e-9).floorToDouble();
  final decimals = math.max(0, -(math.log(step) / math.ln10).floor());
  return double.parse((n * step).toStringAsFixed(decimals));
}

LotResult calculateLots({
  required double entry,
  required double stopLoss,
  double? takeProfit,
  required SizingMode mode,
  required double amount, // $ risk, % risk, or $ target profit
  double balance = 0,
  Instrument instrument = const Instrument('XAUUSD', 'XAU', 'USD', 100, 0.1, ''),
  double? contractSize, // overrides instrument.contractSize
  double? conversionRate, // needed for cross pairs
  double lotStep = 0.01,
}) {
  final contract = contractSize ?? instrument.contractSize;
  if (entry <= 0) throw const CalcError('Enter a valid entry price.');
  if (stopLoss <= 0) throw const CalcError('Enter a valid stop loss.');
  if (stopLoss == entry) {
    throw const CalcError('Stop loss cannot equal the entry price.');
  }
  if (contract <= 0) throw const CalcError('Contract size must be > 0.');
  if (amount <= 0) throw const CalcError('Enter an amount greater than 0.');

  final isBuy = stopLoss < entry;
  final slDistance = (entry - stopLoss).abs();

  double? tpDistance;
  if (takeProfit != null && takeProfit > 0) {
    final tpOnRightSide = isBuy ? takeProfit > entry : takeProfit < entry;
    if (!tpOnRightSide) {
      throw CalcError(isBuy
          ? 'For a BUY (SL below entry) take profit must be above entry.'
          : 'For a SELL (SL above entry) take profit must be below entry.');
    }
    tpDistance = (takeProfit - entry).abs();
  }

  // USD gained/lost per 1.00 lot for a price move of 1.0
  final usdPerPricePerLot =
      contract * instrument.quoteToUsd(entry, conversionRate);

  double rawLots;
  switch (mode) {
    case SizingMode.riskAmount:
      rawLots = amount / (slDistance * usdPerPricePerLot);
    case SizingMode.riskPercent:
      if (balance <= 0) throw const CalcError('Enter your account balance.');
      rawLots = (balance * amount / 100) / (slDistance * usdPerPricePerLot);
    case SizingMode.targetProfit:
      if (tpDistance == null) {
        throw const CalcError('Target profit mode needs a take profit price.');
      }
      rawLots = amount / (tpDistance * usdPerPricePerLot);
  }

  final lots = floorToStep(rawLots, lotStep);
  return LotResult(
    isBuy: isBuy,
    rawLots: rawLots,
    lots: lots,
    slDistance: slDistance,
    tpDistance: tpDistance,
    slPips: slDistance / instrument.pipSize,
    tpPips: tpDistance == null ? null : tpDistance / instrument.pipSize,
    pipValuePerLot: instrument.pipSize * usdPerPricePerLot,
    lossAtLots: lots * slDistance * usdPerPricePerLot,
    profitAtLots:
        tpDistance == null ? null : lots * tpDistance * usdPerPricePerLot,
    riskReward: tpDistance == null ? null : tpDistance / slDistance,
  );
}
