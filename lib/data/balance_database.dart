import 'dart:io';

import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common/sqlite_api.dart'
    hide Transaction;

import '../models/transaction.dart';

/// SQLite storage for SAVEMATE's opening balance and confirmed ledger.
///
/// The versioned schema is deliberately additive. Existing rows are retained
/// by every migration; the v1-to-v2 migration adds transaction metadata with
/// safe defaults for records created by an earlier app version.
class BalanceDatabase {
  BalanceDatabase({
    DatabaseFactory? factory,
    String? databasePath,
    this.databaseName = 'savemate.db',
  })  : _factory = factory ?? sqflite.databaseFactory,
        _explicitPath = databasePath;

  final DatabaseFactory _factory;
  final String? _explicitPath;
  final String databaseName;
  Database? _instance;
  Future<Database>? _opening;

  static const int schemaVersion = 2;

  Future<Database> get database async {
    if (_instance != null) return _instance!;
    return _opening ??= _open();
  }

  Future<Database> _open() async {
    final path = _explicitPath ??
        '${await sqflite.getDatabasesPath()}${Platform.pathSeparator}$databaseName';
    final db = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createV2,
        onUpgrade: _upgrade,
      ),
    );
    _instance = db;
    return db;
  }

  Future<void> _createV1(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        opening_balance_paise INTEGER NOT NULL DEFAULT 0
          CHECK (opening_balance_paise >= 0),
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.insert('accounts', {
      'id': 1,
      'opening_balance_paise': 0,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY NOT NULL,
        type INTEGER NOT NULL CHECK (type IN (0, 1)),
        amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
        timestamp INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX transactions_timestamp_idx ON transactions(timestamp)',
    );
  }

  Future<void> _createV2(Database db, int version) async {
    await _createV1(db);
    await _addV2Columns(db);
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 1) await _createV1(db);
    if (oldVersion < 2) await _addV2Columns(db);
  }

  Future<void> _addV2Columns(DatabaseExecutor db) async {
    await db.execute(
      "ALTER TABLE transactions ADD COLUMN category TEXT",
    );
    await db.execute(
      "ALTER TABLE transactions ADD COLUMN description TEXT",
    );
    await db.execute('''
      ALTER TABLE transactions ADD COLUMN status TEXT NOT NULL DEFAULT 'confirmed'
    ''');
    await db.execute(
      'ALTER TABLE transactions ADD COLUMN created_at INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute('''
      UPDATE transactions SET created_at = timestamp WHERE created_at = 0
    ''');
  }

  Future<BalanceSnapshot> loadSnapshot() async {
    final db = await database;
    final account = await db.query('accounts', where: 'id = 1', limit: 1);
    final rows = await db.query(
      'transactions',
      where: "status = 'confirmed'",
      orderBy: 'timestamp ASC, rowid ASC',
    );
    return BalanceSnapshot(
      openingBalancePaise: account.isEmpty
          ? 0
          : account.first['opening_balance_paise'] as int,
      transactions: rows.map(Transaction.fromDatabase).toList(growable: false),
    );
  }

  Future<void> setOpeningBalance(int amountPaise) async {
    if (amountPaise < 0) throw ArgumentError.value(amountPaise);
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'accounts',
        {
          'id': 1,
          'opening_balance_paise': amountPaise,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Commits a ledger entry only if its ID is new and a debit is affordable.
  /// The check and insert share one SQLite transaction, so racing submissions
  /// cannot overspend or add the same request twice.
  Future<bool> insertTransaction(Transaction transaction) async {
    if (transaction.amountPaise <= 0) return false;
    final db = await database;
    return db.transaction((txn) async {
      final existing = await txn.query(
        'transactions',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [transaction.id],
        limit: 1,
      );
      if (existing.isNotEmpty) return false;

      if (transaction.type == TransactionType.debit) {
        final account = await txn.query(
          'accounts',
          columns: ['opening_balance_paise'],
          where: 'id = 1',
          limit: 1,
        );
        final openingBalance = account.isEmpty
            ? 0
            : account.first['opening_balance_paise'] as int;
        final totals = await txn.rawQuery('''
          SELECT COALESCE(SUM(CASE WHEN type = 0 THEN amount_paise ELSE 0 END), 0) AS credits,
                 COALESCE(SUM(CASE WHEN type = 1 THEN amount_paise ELSE 0 END), 0) AS debits
          FROM transactions WHERE status = 'confirmed'
        ''');
        final currentBalance = openingBalance +
            (totals.first['credits'] as int) -
            (totals.first['debits'] as int);
        if (transaction.amountPaise > currentBalance) return false;
      }

      await txn.insert('transactions', transaction.toDatabase());
      return true;
    });
  }

  Future<void> close() async {
    final db = _instance;
    _instance = null;
    _opening = null;
    if (db != null) await db.close();
  }
}

class BalanceSnapshot {
  const BalanceSnapshot({
    required this.openingBalancePaise,
    required this.transactions,
  });

  final int openingBalancePaise;
  final List<Transaction> transactions;
}

