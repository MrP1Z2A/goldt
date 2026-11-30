import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goldt/main.dart';

void main() {
  testWidgets('pick EURGBP, enter prices and rate, shows lot size',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GoldtApp());
    await tester.tap(find.byKey(const Key('symbol')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(
            of: find.byKey(const Key('symbol')), matching: find.byType(TextField)),
        'EURG');
    await tester.pumpAndSettle();
    await tester.tap(find.text('EURGBP').last);
    await tester.pumpAndSettle();

    expect(find.text('Current GBPUSD rate'), findsOneWidget);

    Future<void> enter(String label, String v) async {
      await tester.enterText(find.widgetWithText(TextField, label), v);
      await tester.pump();
    }

    await enter('Entry price', '0.8500');
    await enter('Stop loss', '0.8450');
    await enter('Current GBPUSD rate', '1.25');

    expect(find.text('0.16'), findsOneWidget);
    expect(find.textContaining('50.0 pips'), findsOneWidget);
  });
}
