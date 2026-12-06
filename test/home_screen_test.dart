import 'package:balance_checker/main.dart';
import 'package:balance_checker/widgets/amount_input_sheet.dart';
import 'package:balance_checker/widgets/recent_activity_section.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_balance_state.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  initializeTestSqlite(noIsolateFactory: true);
  tearDown(closeTestBalanceStates);
  testWidgets('renders home screen cards, Recent Activity, and large font sizes',
      (WidgetTester tester) async {
    final state = createTestBalanceState();

    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    expect(find.text('Main Balance'), findsOneWidget);
    expect(find.text('Set Balance'), findsOneWidget);
    expect(find.text('Credited Today'), findsOneWidget);
    expect(find.text('Spent Today'), findsOneWidget);
    expect(find.text('Daily Savings'), findsOneWidget);
    expect(find.text('Saved ₹0 more than yesterday'), findsOneWidget);
    expect(find.text('Recent Activity'), findsOneWidget);
    expect(find.text('No transactions yet.'), findsOneWidget);
    expect(find.text('+ Credit Money'), findsOneWidget);
    expect(find.text('- Spend Money'), findsOneWidget);

    final zeroTexts = tester.widgetList<Text>(find.text('₹0')).toList();
    expect(zeroTexts.length, 3);
    for (final text in zeroTexts) {
      expect(text.style?.fontSize ?? 0, greaterThanOrEqualTo(36.0));
    }

    for (final label in [
      'Main Balance',
      'Credited Today',
      'Spent Today',
      'Daily Savings',
    ]) {
      final text = tester.widget<Text>(find.text(label));
      expect(text.style?.fontSize ?? 0, greaterThanOrEqualTo(18.0));
    }
  });

  testWidgets(
      'Set Balance updates opening balance without counting as today income',
      (WidgetTester tester) async {
    final state = createTestBalanceState();

    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Set Balance'));
    await tester.pumpAndSettle();

    expect(find.text('Set Starting Balance'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '5000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(state.openingBalancePaise, 500000);
    expect(state.mainBalancePaise, 500000);
    expect(state.creditedTodayPaise, 0);
    expect(state.transactions, isEmpty);
    expect(find.text('₹5,000'), findsOneWidget);
  });

  testWidgets(
      'Credit flow shows question, slider, expanded presets, confirmation step, and updates Recent Activity',
      (WidgetTester tester) async {
    final fixedNow = DateTime(2026, 12, 5, 21, 15);
    final state = createTestBalanceState(now: () => fixedNow);

    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('+ Credit Money'));
    await tester.pumpAndSettle();

    final sheetFinder = find.byType(AmountInputSheet);
    expect(sheetFinder, findsOneWidget);
    expect(find.text('Add Money'), findsOneWidget);
    expect(find.text('How much money did you receive?'), findsOneWidget);

    // Slider goes from ₹0 to ₹1,000 stepping by ₹10.
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.min, 0);
    expect(slider.max, 1000);
    expect(slider.divisions, 100);

    // All 9 quick-tap preset buttons are rendered.
    for (final preset in [
      '₹10',
      '₹20',
      '₹50',
      '₹100',
      '₹200',
      '₹500',
      '₹1,000',
      '₹2,000',
      '₹5,000',
    ]) {
      expect(
        find.descendant(of: sheetFinder, matching: find.text(preset)),
        findsWidgets,
      );
    }

    // Dragging slider changes the live amount in ₹10 increments.
    await tester.drag(find.byType(Slider), const Offset(120, 0));
    await tester.pump();
    final updatedSlider = tester.widget<Slider>(find.byType(Slider));
    expect(updatedSlider.value, greaterThan(0));
    expect(updatedSlider.value.round() % 10, 0);

    // Selecting ₹500 and tapping Continue opens the confirmation step.
    await tester.tap(find.widgetWithText(OutlinedButton, '₹500'));
    await tester.pump();

    final continueFinder = find.widgetWithText(FilledButton, 'Continue');
    expect(tester.getSize(continueFinder).height, greaterThanOrEqualTo(64.0));
    await tester.tap(continueFinder);
    await tester.pumpAndSettle();

    expect(
      find.text('You are adding ₹500 to your balance.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'CONFIRM'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'CANCEL'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'CONFIRM'));
    await tester.pumpAndSettle();

    expect(sheetFinder, findsNothing);
    expect(state.mainBalancePaise, 50000);
    expect(state.creditedTodayPaise, 50000);
    expect(find.text('Saved ₹500 more than yesterday'), findsOneWidget);
    expect(find.text('Added ₹500 to your balance.'), findsOneWidget);

    // Recent Activity displays the confirmed credit transaction.
    final activityFinder = find.byType(RecentActivitySection);
    expect(
      find.descendant(of: activityFinder, matching: find.text('Credited')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: activityFinder, matching: find.text('+₹500')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: activityFinder,
        matching: find.text('5 Dec, 9:15 PM'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('CANCEL on confirmation step leaves balance unchanged',
      (WidgetTester tester) async {
    final state = createTestBalanceState(openingBalancePaise: 100000);

    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('+ Credit Money'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, '₹2,000'));
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(
      find.text('You are adding ₹2,000 to your balance.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'CANCEL'));
    await tester.pumpAndSettle();

    expect(find.byType(AmountInputSheet), findsNothing);
    expect(state.mainBalancePaise, 100000);
    expect(state.transactions, isEmpty);
  });

  testWidgets('Custom numeric keypad allows entering any amount',
      (WidgetTester tester) async {
    final state = createTestBalanceState();

    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('+ Credit Money'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Other Amount (Keypad)'));
    await tester.pumpAndSettle();

    expect(find.byType(Slider), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, '1'));
    await tester.tap(find.widgetWithText(OutlinedButton, '5'));
    final zeroKey = find.widgetWithText(OutlinedButton, '0');
    await tester.ensureVisible(zeroKey);
    await tester.pumpAndSettle();
    await tester.tap(zeroKey);
    await tester.tap(zeroKey);
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(AmountInputSheet),
        matching: find.text('₹1,500'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'CONFIRM'));
    await tester.pumpAndSettle();

    expect(state.mainBalancePaise, 150000);
    expect(state.creditedTodayPaise, 150000);
  });

  testWidgets(
      'Spend flow blocks insufficient balance, confirms valid spend, and updates Recent Activity',
      (WidgetTester tester) async {
    final fixedNow = DateTime(2026, 12, 5, 16, 45);
    final state = createTestBalanceState(
      openingBalancePaise: 30000, // ₹300
      now: () => fixedNow,
    );

    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('- Spend Money'));
    await tester.pumpAndSettle();

    expect(find.text('Spend Money'), findsOneWidget);
    expect(find.text('How much money did you spend?'), findsOneWidget);

    // Selecting ₹500 when balance is ₹300 shows warning and disables Continue.
    await tester.tap(find.widgetWithText(OutlinedButton, '₹500'));
    await tester.pump();

    expect(
      find.text('Cannot spend more than your balance (₹300).'),
      findsOneWidget,
    );
    final disabledContinue = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continue'),
    );
    expect(disabledContinue.onPressed, isNull);

    // Selecting ₹200 clears warning and opens confirmation step.
    await tester.tap(find.widgetWithText(OutlinedButton, '₹200'));
    await tester.pump();

    expect(
      find.text('Cannot spend more than your balance (₹300).'),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('You are spending ₹200.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'CONFIRM'));
    await tester.pumpAndSettle();

    expect(state.mainBalancePaise, 10000);
    expect(state.spentTodayPaise, 20000);
    expect(find.text('Spent ₹200 more than yesterday'), findsOneWidget);
    expect(find.text('Spent ₹200 from your balance.'), findsOneWidget);

    final activityFinder = find.byType(RecentActivitySection);
    expect(
      find.descendant(of: activityFinder, matching: find.text('Spent')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: activityFinder, matching: find.text('-₹200')),
      findsOneWidget,
    );
  });

  testWidgets('CONFIRM button prevents duplicate submission on double-tap',
      (WidgetTester tester) async {
    final state = createTestBalanceState();

    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('+ Credit Money'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, '₹100'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    final confirmFinder = find.widgetWithText(FilledButton, 'CONFIRM');
    await tester.tap(confirmFinder);
    await tester.tap(confirmFinder, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(state.transactions.length, 1);
    expect(state.mainBalancePaise, 10000);
    expect(state.creditedTodayPaise, 10000);
  });
}
