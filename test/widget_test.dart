import 'package:flutter_test/flutter_test.dart';
import 'package:goldt/calculator.dart';

void main() {
  test('buy: risk \$100 with \$5 stop = 0.20 lots', () {
    final r = calculateLots(
      entry: 2650,
      stopLoss: 2645,
      takeProfit: 2665,
      mode: SizingMode.riskAmount,
      amount: 100,
    );
    expect(r.isBuy, true);
    expect(r.lots, 0.20);
    expect(r.lossAtLots, closeTo(100, 1e-9));
    expect(r.profitAtLots, closeTo(300, 1e-9));
    expect(r.riskReward, closeTo(3, 1e-9));
  });

  test('sell: 1% of 10,000 with \$3 stop rounds down to 0.33', () {
    final r = calculateLots(
      entry: 2650,
      stopLoss: 2653,
      mode: SizingMode.riskPercent,
      amount: 1,
      balance: 10000,
    );
    expect(r.isBuy, false);
    expect(r.lots, 0.33);
  });

  test('target profit \$500 with \$10 TP = 0.50 lots', () {
    final r = calculateLots(
      entry: 2650,
      stopLoss: 2640,
      takeProfit: 2660,
      mode: SizingMode.targetProfit,
      amount: 500,
    );
    expect(r.lots, 0.50);
    expect(r.lossAtLots, closeTo(500, 1e-9));
  });

  Instrument pair(String s) => instruments.firstWhere((i) => i.symbol == s);

  test('EURUSD: 50 pip stop, risk \$100 = 0.20 lots', () {
    final r = calculateLots(
      entry: 1.1000,
      stopLoss: 1.0950,
      mode: SizingMode.riskAmount,
      amount: 100,
      instrument: pair('EURUSD'),
    );
    expect(r.lots, 0.20);
    expect(r.slPips, closeTo(50, 1e-6));
    expect(r.pipValuePerLot, closeTo(10, 1e-9));
  });

  test('USDJPY: 50 pip stop at 150.00, risk \$100 = 0.30 lots', () {
    final r = calculateLots(
      entry: 150.00,
      stopLoss: 149.50,
      mode: SizingMode.riskAmount,
      amount: 100,
      instrument: pair('USDJPY'),
    );
    expect(r.slPips, closeTo(50, 1e-6));
    expect(r.lots, 0.30);
  });

  test('EURGBP cross uses GBPUSD rate', () {
    final i = pair('EURGBP');
    expect(i.conversionSymbol, 'GBPUSD');
    final r = calculateLots(
      entry: 0.8500,
      stopLoss: 0.8450,
      mode: SizingMode.riskAmount,
      amount: 100,
      instrument: i,
      conversionRate: 1.25,
    );
    // 100000 x 0.005 GBP = 500 GBP = $625 per lot
    expect(r.lots, 0.16);
  });

  test('EURJPY cross uses USDJPY rate and divides', () {
    final i = pair('EURJPY');
    expect(i.conversionSymbol, 'USDJPY');
    final r = calculateLots(
      entry: 162.00,
      stopLoss: 161.00,
      mode: SizingMode.riskAmount,
      amount: 200,
      instrument: i,
      conversionRate: 150,
    );
    // 100000 x 1.00 JPY = 100000 JPY = $666.67 per lot
    expect(r.lots, 0.30);
  });

  test('cross pair without conversion rate throws', () {
    expect(
      () => calculateLots(
        entry: 0.85,
        stopLoss: 0.845,
        mode: SizingMode.riskAmount,
        amount: 100,
        instrument: pair('EURGBP'),
      ),
      throwsA(isA<CalcError>()),
    );
  });

  test('TP on wrong side throws', () {
    expect(
      () => calculateLots(
        entry: 2650,
        stopLoss: 2640,
        takeProfit: 2630,
        mode: SizingMode.riskAmount,
        amount: 100,
      ),
      throwsA(isA<CalcError>()),
    );
  });
}
