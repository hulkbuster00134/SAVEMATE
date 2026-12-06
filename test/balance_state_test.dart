import 'package:balance_checker/models/transaction.dart';
import 'package:balance_checker/utils/currency_formatter.dart';
import 'package:balance_checker/utils/date_time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_balance_state.dart';

void main() {
  initializeTestSqlite();
  tearDown(closeTestBalanceStates);
  group('formatPaise and formatRupees', () {
    test('formats zero, whole rupees, fractional paise, and negatives', () {
      expect(formatPaise(0), '₹0');
      expect(formatPaise(50000), '₹500');
      expect(formatPaise(50050), '₹500.50');
      expect(formatPaise(50005), '₹500.05');
      expect(formatPaise(100000), '₹1,000');
      expect(formatPaise(12500000), '₹1,25,000');
      expect(formatPaise(-25000), '-₹250');
      expect(formatPaise(-25075), '-₹250.75');

      expect(formatRupees(0), '₹0');
      expect(formatRupees(500), '₹500');
      expect(formatRupees(125000), '₹1,25,000');
    });

    test('formatTransactionDateTime formats date and 12-hour time', () {
      expect(
        formatTransactionDateTime(DateTime(2026, 12, 5, 21, 14)),
        '5 Dec, 9:14 PM',
      );
      expect(
        formatTransactionDateTime(DateTime(2026, 1, 12, 0, 5)),
        '12 Jan, 12:05 AM',
      );
      expect(
        formatTransactionDateTime(DateTime(2026, 7, 3, 12, 0)),
        '3 Jul, 12:00 PM',
      );
    });
  });

  group('BalanceState', () {
    test('starts with zero defaults and neutral daily savings message', () async {
      final state = createTestBalanceState();
      await state.initialize();

      expect(state.openingBalancePaise, 0);
      expect(state.mainBalancePaise, 0);
      expect(state.creditedTodayPaise, 0);
      expect(state.spentTodayPaise, 0);
      expect(state.todayNetSavingsPaise, 0);
      expect(state.yesterdayNetSavingsPaise, 0);
      expect(state.savingsDifferenceVsYesterdayPaise, 0);
      expect(state.isSavingsAheadOrEqual, isTrue);
      expect(state.dailySavingsSummary, 'Saved ₹0 more than yesterday');
      expect(state.transactions, isEmpty);
    });

    test(
        'setting opening balance updates main balance without counting as today credit',
        () async {
      final state = createTestBalanceState();
      await state.initialize();

      await state.setOpeningBalancePaise(500000);
      expect(state.openingBalancePaise, 500000);
      expect(state.mainBalancePaise, 500000);
      expect(state.creditedTodayPaise, 0);
      expect(state.todayNetSavingsPaise, 0);
      expect(state.transactions, isEmpty);

      await state.setStartingBalance(-100);
      expect(state.openingBalancePaise, 0);
      expect(state.mainBalancePaise, 0);
    });

    test(
        'enforces exact balance, daily totals, and positive/negative yesterday comparisons',
        () async {
      final today = DateTime(2026, 12, 5, 10, 30);
      final yesterday = DateTime(2026, 12, 4, 18, 0);

      // Yesterday: credited ₹600, spent ₹200 => yesterday net = ₹400.
      final state = createTestBalanceState(
        openingBalancePaise: 100000, // ₹1,000 opening
        now: () => today,
        initialTransactions: [
          Transaction(
            id: 'y-credit',
            type: TransactionType.credit,
            amountPaise: 60000,
            timestamp: yesterday,
          ),
          Transaction(
            id: 'y-debit',
            type: TransactionType.debit,
            amountPaise: 20000,
            timestamp: yesterday,
          ),
        ],
      );
      await state.initialize();

      // Current balance = 1000 + 600 - 200 = ₹1,400 (140000 paise)
      expect(state.mainBalancePaise, 140000);
      expect(state.creditedTodayPaise, 0);
      expect(state.spentTodayPaise, 0);
      expect(state.yesterdayNetSavingsPaise, 40000);
      expect(state.savingsDifferenceVsYesterdayPaise, -40000);
      expect(state.isSavingsAheadOrEqual, isFalse);
      expect(state.dailySavingsSummary, 'Spent ₹400 more than yesterday');

      // Credit ₹700 today => today net = ₹700, diff = +₹300
      expect(await state.creditMoneyPaise(70000), isTrue);
      expect(state.mainBalancePaise, 210000);
      expect(state.creditedTodayPaise, 70000);
      expect(state.todayNetSavingsPaise, 70000);
      expect(state.savingsDifferenceVsYesterdayPaise, 30000);
      expect(state.isSavingsAheadOrEqual, isTrue);
      expect(state.dailySavingsSummary, 'Saved ₹300 more than yesterday');

      // Spend ₹500 today => today net = ₹200, diff = -₹200
      expect(await state.spendMoneyPaise(50000), isTrue);
      expect(state.mainBalancePaise, 160000);
      expect(state.spentTodayPaise, 50000);
      expect(state.todayNetSavingsPaise, 20000);
      expect(state.savingsDifferenceVsYesterdayPaise, -20000);
      expect(state.isSavingsAheadOrEqual, isFalse);
      expect(state.dailySavingsSummary, 'Spent ₹200 more than yesterday');

      // Recent activity returns newest first.
      expect(state.recentTransactions.first.type, TransactionType.debit);
      expect(state.recentTransactions.first.amountPaise, 50000);
    });

    test('rejects insufficient balance spends and zero/negative amounts', () async {
      final state = createTestBalanceState(openingBalancePaise: 30000); // ₹300
      await state.initialize();

      expect(await state.creditMoneyPaise(0), isFalse);
      expect(await state.creditMoneyPaise(-500), isFalse);
      expect(await state.spendMoneyPaise(0), isFalse);
      expect(await state.spendMoneyPaise(-100), isFalse);
      expect(await state.spendMoneyPaise(50000), isFalse);

      expect(state.mainBalancePaise, 30000);
      expect(state.creditedTodayPaise, 0);
      expect(state.spentTodayPaise, 0);
      expect(state.transactions, isEmpty);
    });

    test('prevents duplicate recording when the same requestId is submitted twice',
        () async {
      final state = createTestBalanceState(openingBalancePaise: 50000);
      await state.initialize();

      expect(await state.creditMoneyPaise(20000, requestId: 'dup-credit'), isTrue);
      expect(await state.creditMoneyPaise(20000, requestId: 'dup-credit'), isFalse);
      expect(state.mainBalancePaise, 70000);
      expect(state.creditedTodayPaise, 20000);
      expect(state.transactions.length, 1);

      expect(await state.spendMoneyPaise(10000, requestId: 'dup-spend'), isTrue);
      expect(await state.spendMoneyPaise(10000, requestId: 'dup-spend'), isFalse);
      expect(state.mainBalancePaise, 60000);
      expect(state.spentTodayPaise, 10000);
      expect(state.transactions.length, 2);
    });
  });
}
