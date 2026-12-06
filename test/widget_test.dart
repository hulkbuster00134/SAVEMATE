import 'package:balance_checker/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_balance_state.dart';

void main() {
  tearDown(closeTestBalanceStates);

  testWidgets('BalanceCheckerApp smoke test', (WidgetTester tester) async {
    initializeTestSqlite(noIsolateFactory: true);
    final state = createTestBalanceState();
    await state.initialize();
    await tester.pumpWidget(BalanceCheckerApp(balanceState: state));
    await tester.pump();
    await tester.pump();

    expect(find.text('My Money'), findsOneWidget);
    expect(find.text('Main Balance'), findsOneWidget);
    expect(find.text('+ Credit Money'), findsOneWidget);
    expect(find.text('- Spend Money'), findsOneWidget);
  });
}
