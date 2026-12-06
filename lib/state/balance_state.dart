import 'package:flutter/foundation.dart';

import '../data/balance_database.dart';
import '../models/transaction.dart';
import '../utils/currency_formatter.dart';

/// Observable view of the SQLite ledger used by the existing dashboard.
///
/// A mutation reaches listeners only after the SQLite transaction commits.
class BalanceState extends ChangeNotifier {
  BalanceState({
    int openingBalancePaise = 0,
    List<Transaction> initialTransactions = const [],
    DateTime Function()? now,
    BalanceDatabase? database,
  })  : _seedOpeningBalancePaise = openingBalancePaise < 0 ? 0 : openingBalancePaise,
        _seedTransactions = List<Transaction>.unmodifiable(initialTransactions),
        _database = database ?? BalanceDatabase(),
        _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final BalanceDatabase _database;
  final int _seedOpeningBalancePaise;
  final List<Transaction> _seedTransactions;
  final List<Transaction> _transactions = [];
  final Set<String> _processedIds = <String>{};

  int _openingBalancePaise = 0;
  int _idCounter = 0;
  bool _initialized = false;
  Future<void>? _initializing;

  bool get isInitialized => _initialized;

  /// Opens/migrates the local database and reloads the ledger.
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    var snapshot = await _database.loadSnapshot();
    // Constructor seeds are useful for isolated in-memory test fixtures and
    // import paths. They are only applied to a new, empty ledger.
    if (snapshot.transactions.isEmpty &&
        snapshot.openingBalancePaise == 0 &&
        (_seedOpeningBalancePaise > 0 || _seedTransactions.isNotEmpty)) {
      if (_seedOpeningBalancePaise > 0) {
        await _database.setOpeningBalance(_seedOpeningBalancePaise);
      }
      for (final transaction in _seedTransactions) {
        await _database.insertTransaction(transaction);
      }
      snapshot = await _database.loadSnapshot();
    }
    _applySnapshot(snapshot);
    _initialized = true;
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) await initialize();
  }

  Future<void> _reloadFromDatabase() async {
    _applySnapshot(await _database.loadSnapshot());
  }

  void _applySnapshot(BalanceSnapshot snapshot) {
    _openingBalancePaise = snapshot.openingBalancePaise;
    _transactions
      ..clear()
      ..addAll(snapshot.transactions);
    _processedIds
      ..clear()
      ..addAll(snapshot.transactions.map((tx) => tx.id));
  }

  /// Initial opening balance, stored separately from income transactions.
  int get openingBalancePaise => _openingBalancePaise;

  /// Confirmed transactions in chronological order.
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  /// Confirmed transactions, newest first.
  List<Transaction> get recentTransactions =>
      List.unmodifiable(_transactions.reversed);

  int get totalCreditsPaise => _sumByType(TransactionType.credit);
  int get totalDebitsPaise => _sumByType(TransactionType.debit);

  /// Opening balance + confirmed credits - confirmed debits.
  int get mainBalancePaise =>
      _openingBalancePaise + totalCreditsPaise - totalDebitsPaise;

  int get creditedTodayPaise =>
      _sumByTypeForDate(TransactionType.credit, _todayDate());
  int get spentTodayPaise =>
      _sumByTypeForDate(TransactionType.debit, _todayDate());
  int get todayNetSavingsPaise => creditedTodayPaise - spentTodayPaise;
  int get creditedYesterdayPaise =>
      _sumByTypeForDate(TransactionType.credit, _yesterdayDate());
  int get spentYesterdayPaise =>
      _sumByTypeForDate(TransactionType.debit, _yesterdayDate());
  int get yesterdayNetSavingsPaise =>
      creditedYesterdayPaise - spentYesterdayPaise;
  int get savingsDifferenceVsYesterdayPaise =>
      todayNetSavingsPaise - yesterdayNetSavingsPaise;
  bool get isSavingsAheadOrEqual => savingsDifferenceVsYesterdayPaise >= 0;

  String get dailySavingsSummary {
    final diff = savingsDifferenceVsYesterdayPaise;
    if (diff >= 0) return 'Saved ${formatPaise(diff)} more than yesterday';
    return 'Spent ${formatPaise(diff.abs())} more than yesterday';
  }

  String get dailyNetBreakdownText =>
      "Today's net: ${formatPaise(todayNetSavingsPaise)} • Yesterday: ${formatPaise(yesterdayNetSavingsPaise)}";

  Future<void> setOpeningBalancePaise(int amountPaise) async {
    await _ensureInitialized();
    if (amountPaise < 0) amountPaise = 0;
    if (_openingBalancePaise == amountPaise) return;
    await _database.setOpeningBalance(amountPaise);
    await _reloadFromDatabase();
    notifyListeners();
  }

  Future<void> setStartingBalance(int amountRupees) =>
      setOpeningBalancePaise(amountRupees < 0 ? 0 : amountRupees * 100);

  Future<bool> creditMoneyPaise(int amountPaise, {String? requestId}) async {
    await _ensureInitialized();
    if (amountPaise <= 0) return false;
    final id = requestId ?? _nextTransactionId();
    if (_processedIds.contains(id)) return false;
    final saved = await _database.insertTransaction(
      Transaction(
        id: id,
        type: TransactionType.credit,
        amountPaise: amountPaise,
        timestamp: _now(),
      ),
    );
    if (!saved) return false;
    await _reloadFromDatabase();
    notifyListeners();
    return true;
  }

  Future<bool> creditMoney(int amountRupees, {String? requestId}) =>
      creditMoneyPaise(amountRupees * 100, requestId: requestId);

  Future<bool> spendMoneyPaise(int amountPaise, {String? requestId}) async {
    await _ensureInitialized();
    if (amountPaise <= 0 || amountPaise > mainBalancePaise) return false;
    final id = requestId ?? _nextTransactionId();
    if (_processedIds.contains(id)) return false;
    final saved = await _database.insertTransaction(
      Transaction(
        id: id,
        type: TransactionType.debit,
        amountPaise: amountPaise,
        timestamp: _now(),
      ),
    );
    if (!saved) return false;
    await _reloadFromDatabase();
    notifyListeners();
    return true;
  }

  Future<bool> spendMoney(int amountRupees, {String? requestId}) =>
      spendMoneyPaise(amountRupees * 100, requestId: requestId);

  DateTime _todayDate() {
    final current = _now();
    return DateTime(current.year, current.month, current.day);
  }

  DateTime _yesterdayDate() {
    final current = _now();
    return DateTime(current.year, current.month, current.day - 1);
  }

  int _sumByType(TransactionType type) => _transactions
      .where((tx) => tx.type == type && tx.status == TransactionStatus.confirmed)
      .fold(0, (sum, tx) => sum + tx.amountPaise);

  int _sumByTypeForDate(TransactionType type, DateTime date) => _transactions
      .where((tx) =>
          tx.type == type &&
          tx.status == TransactionStatus.confirmed &&
          _isSameDay(tx.timestamp, date))
      .fold(0, (sum, tx) => sum + tx.amountPaise);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _nextTransactionId() {
    _idCounter += 1;
    return 'tx_${_now().microsecondsSinceEpoch}_$_idCounter';
  }

  Future<void> closeDatabase() => _database.close();
}
