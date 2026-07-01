import 'dart:math';

enum CommitType {
  depositSpecific,
  depositAllocated,
  expenseSpecific,
  expenseSplit,
  allocationChange,
  initialSetup
}

class TransactionCommit {
  final String id;
  final DateTime timestamp;
  final CommitType type;
  final double amount;
  final String description;
  final String comment;
  final Map<String, dynamic> metadata;

  const TransactionCommit({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.amount,
    required this.description,
    required this.comment,
    this.metadata = const {},
  });

  String get shortHash => id.length > 7 ? id.substring(0, 7) : id;

  static String generateHash() {
    final rand = Random();
    const chars = 'abcdef0123456789';
    return List.generate(40, (index) => chars[rand.nextInt(chars.length)]).join();
  }

  TransactionCommit copyWith({
    String? id,
    DateTime? timestamp,
    CommitType? type,
    double? amount,
    String? description,
    String? comment,
    Map<String, dynamic>? metadata,
  }) {
    return TransactionCommit(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      comment: comment ?? this.comment,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'type': type.name,
      'amount': amount,
      'description': description,
      'comment': comment,
      'metadata': metadata,
    };
  }

  factory TransactionCommit.fromMap(Map<String, dynamic> map) {
    return TransactionCommit(
      id: map['id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      type: CommitType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => CommitType.initialSetup,
      ),
      amount: (map['amount'] as num).toDouble(),
      description: map['description'] as String,
      comment: map['comment'] as String,
      metadata: map['metadata'] as Map<String, dynamic>? ?? const {},
    );
  }
}
