class Category {
  final String id;
  final String name;
  final String description;
  final String emoji;
  final double allocationPercentage;
  final double balance;

  const Category({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.allocationPercentage,
    required this.balance,
  });

  Category copyWith({
    String? id,
    String? name,
    String? description,
    String? emoji,
    double? allocationPercentage,
    double? balance,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      emoji: emoji ?? this.emoji,
      allocationPercentage: allocationPercentage ?? this.allocationPercentage,
      balance: balance ?? this.balance,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'emoji': emoji,
      'allocationPercentage': allocationPercentage,
      'balance': balance,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      emoji: map['emoji'] as String,
      allocationPercentage: (map['allocationPercentage'] as num).toDouble(),
      balance: (map['balance'] as num).toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
