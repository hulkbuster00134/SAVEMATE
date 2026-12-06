import 'dart:io';

import 'package:balance_checker/data/balance_database.dart';
import 'package:balance_checker/models/transaction.dart';
import 'package:balance_checker/state/balance_state.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

bool _useNoIsolateFactory = false;

void initializeTestSqlite({bool noIsolateFactory = false}) {
  sqfliteFfiInit();
  _useNoIsolateFactory = noIsolateFactory;
  if (noIsolateFactory) {
    databaseFactory = databaseFactoryFfiNoIsolate;
  }
}

final List<(BalanceState, Directory)> _testStates = [];

BalanceState createTestBalanceState({
  int openingBalancePaise = 0,
  List<Transaction> initialTransactions = const [],
  DateTime Function()? now,
}) {
  final directory = Directory.systemTemp.createTempSync('savemate_sqlite_test_');
  final state = BalanceState(
      openingBalancePaise: openingBalancePaise,
      initialTransactions: initialTransactions,
      now: now,
      database: BalanceDatabase(
        factory: _useNoIsolateFactory
            ? databaseFactoryFfiNoIsolate
            : databaseFactoryFfi,
        databasePath: _useNoIsolateFactory
            ? inMemoryDatabasePath
            : '${directory.path}${Platform.pathSeparator}test.db',
      ),
  );

  _testStates.add((state, directory));
  return state;
}

Future<void> closeTestBalanceStates() async {
  for (final (state, directory) in _testStates) {
    await state.closeDatabase();
    if (directory.existsSync()) await directory.delete(recursive: true);
  }
  _testStates.clear();
}
