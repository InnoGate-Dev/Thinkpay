import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:Thinkpay/ui/pages/loan/add_loan_page.dart';

void main() {
  testWidgets('auto-calculates monthly payment when rate and duration are entered', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AddLoanPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Enter Principal = 100,000
    final amountFinder = find.widgetWithText(TextFormField, '0.00').first;
    await tester.enterText(amountFinder, '100000');

    // Enter Interest Rate = 10
    final rateFinder = find.widgetWithText(TextFormField, '0').first;
    await tester.enterText(rateFinder, '10');

    // Enter Duration = 12
    final durationFinder = find.widgetWithText(TextFormField, '0').last;
    await tester.enterText(durationFinder, '12');

    await tester.pump();

    // Expected monthly payment = (100,000 + (100,000 * 0.10)) / 12 = 110,000 / 12 = 9166.67
    final paymentField = tester.widget<TextFormField>(
      find.byWidgetPredicate((w) => w is TextFormField && w.controller?.text == '9166.67'),
    );
    expect(paymentField, findsOneWidget);
  });

  testWidgets('auto-calculates interest rate when monthly payment and duration are entered', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AddLoanPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Enter Principal = 100,000
    final amountFinder = find.widgetWithText(TextFormField, '0.00').first;
    await tester.enterText(amountFinder, '100000');

    // Enter Duration = 12
    final durationFinder = find.widgetWithText(TextFormField, '0').last;
    await tester.enterText(durationFinder, '12');

    // Enter Monthly Payment = 10000
    final paymentFinder = find.widgetWithText(TextFormField, '0.00').last;
    await tester.enterText(paymentFinder, '10000');

    await tester.pump();

    // Expected total payable = 10000 * 12 = 120,000
    // Total interest = 20,000
    // Interest rate = (20,000 / 100,000) * 100 = 20
    final rateField = tester.widget<TextFormField>(
      find.byWidgetPredicate((w) => w is TextFormField && w.controller?.text == '20'),
    );
    expect(rateField, findsOneWidget);
  });
}
