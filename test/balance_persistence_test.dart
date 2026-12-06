import 'dart:io';

import 'package:balance_checker/data/balance_database.dart';
import 'package:balance_checker/models/transaction.dart' as ledger;
import 'package:balance_checker/state/balance_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late String databasePath;
  late BalanceState state;

  BalanceDatabase createDatabase() => BalanceDatabase(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('savemate_persistence_');
    databasePath = '${directory.path}${Platform.pathSeparator}savemate.db';
    state = BalanceState(
      database: createDatabase(),
      now: () => DateTime(2026, 12, 6, 10, 30),
    );
    await state.initialize();
  });

  tearDown(() async {
    await state.closeDatabase();
    if (directory.existsSync()) await directory.delete(recursive: true);
  });

  test('credit and debit survive reopening with correct balance and daily totals',
      () async {
    await state.setOpeningBalancePaise(100000); // ₹1,000
    expect(await state.creditMoneyPaise(50050, requestId: 'credit-1'), isTrue);
    expect(await state.spendMoneyPaise(12525, requestId: 'debit-1'), isTrue);

    await state.closeDatabase();
    state = BalanceState(
      database: createDatabase(),
      now: () => DateTime(2026, 12, 6, 10, 30),
    );
    await state.initialize();

    expect(state.openingBalancePaise, 100000);
    expect(state.mainBalancePaise, 137525);
    expect(state.creditedTodayPaise, 50050);
    expect(state.spentTodayPaise, 12525);
    expect(state.todayNetSavingsPaise, 37525);
    expect(state.transactions, hasLength(2));
    expect(state.recentTransactions.first.id, 'debit-1');
    expect(state.recentTransactions.last.amountPaise, 50050);
    expect(state.recentTransactions.last.timestamp,
        DateTime(2026, 12, 6, 10, 30));
  });

  test('rejects invalid amounts, insufficient funds, and duplicate request IDs',
      () async {
    await state.setOpeningBalancePaise(30000);
    expect(await state.creditMoneyPaise(0), isFalse);
    expect(await state.creditMoneyPaise(-1), isFalse);
    expect(await state.spendMoneyPaise(0), isFalse);
    expect(await state.spendMoneyPaise(-1), isFalse);
    expect(await state.spendMoneyPaise(30001), isFalse);

    expect(await state.creditMoneyPaise(10000, requestId: 'same-id'), isTrue);
    expect(await state.creditMoneyPaise(10000, requestId: 'same-id'), isFalse);
    expect(await state.spendMoneyPaise(10000, requestId: 'same-id'), isFalse);
    expect(state.mainBalancePaise, 40000);
    expect(state.transactions, hasLength(1));
  });

  test('upgrades a version 1 database without losing its transaction rows',
      () async {
    await state.closeDatabase();
    final legacyPath = '${directory.path}${Platform.pathSeparator}legacy.db';
    databasePath = legacyPath;
    final legacy = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE accounts (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              opening_balance_paise INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.insert('accounts', {
            'id': 1,
            'opening_balance_paise': 50000,
            'updated_at': 1,
          });
          await db.execute('''
            CREATE TABLE transactions (
              id TEXT PRIMARY KEY NOT NULL,
              type INTEGER NOT NULL,
              amount_paise INTEGER NOT NULL,
              timestamp INTEGER NOT NULL
            )
          ''');
          await db.insert('transactions', {
            'id': 'legacy-credit',
            'type': ledger.TransactionType.credit.index,
            'amount_paise': 2500,
            'timestamp': DateTime(2026, 12, 5, 12).millisecondsSinceEpoch,
          });
        },
      ),
    );
    await legacy.close();

    state = BalanceState(database: createDatabase());
    await state.initialize();

    expect(state.openingBalancePaise, 50000);
    expect(state.mainBalancePaise, 52500);
    expect(state.transactions, hasLength(1));
    expect(state.transactions.single.id, 'legacy-credit');
    expect(state.transactions.single.status, ledger.TransactionStatus.confirmed);
    expect(state.transactions.single.createdAt,
        state.transactions.single.timestamp);
  });
}
