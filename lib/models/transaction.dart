/// Type of money movement recorded in the ledger.
enum TransactionType {
  credit,
  debit,
}

/// Immutable financial transaction stored internally in integer paise.
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.amountPaise,
    required this.timestamp,
    this.category,
    this.description,
    this.status = TransactionStatus.confirmed,
    DateTime? createdAt,
  })  : createdAt = createdAt ?? timestamp,
        assert(amountPaise > 0, 'Transaction amountPaise must be positive');

  final String id;
  final TransactionType type;
  final int amountPaise;
  final DateTime timestamp;
  final String? category;
  final String? description;
  final TransactionStatus status;
  final DateTime createdAt;

  Map<String, Object?> toDatabase() => {
        'id': id,
        'type': type.index,
        'amount_paise': amountPaise,
        'timestamp': timestamp.toUtc().millisecondsSinceEpoch,
        'category': category,
        'description': description,
        'status': status.name,
        'created_at': createdAt.toUtc().millisecondsSinceEpoch,
      };

  factory Transaction.fromDatabase(Map<String, Object?> row) => Transaction(
        id: row['id'] as String,
        type: TransactionType.values[row['type'] as int],
        amountPaise: row['amount_paise'] as int,
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          row['timestamp'] as int,
          isUtc: true,
        ).toLocal(),
        category: row['category'] as String?,
        description: row['description'] as String?,
        status: TransactionStatus.values.firstWhere(
          (value) => value.name == row['status'],
          orElse: () => TransactionStatus.confirmed,
        ),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          row['created_at'] as int,
          isUtc: true,
        ).toLocal(),
      );
}

enum TransactionStatus { confirmed }
