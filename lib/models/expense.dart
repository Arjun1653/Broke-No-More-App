class Expense {
  final int? id;
  final String description;
  final double amount;
  final String category;
  final String wallet;
  final String date;
  final String source; // 'manual' or 'sms'
  final String? rawSms;
  final DateTime createdAt;

  Expense({
    this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.wallet,
    required this.date,
    this.source = 'manual',
    this.rawSms,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'description': description,
        'amount': amount,
        'category': category,
        'wallet': wallet,
        'date': date,
        'source': source,
        'raw_sms': rawSms,
        'created_at': createdAt.toIso8601String(),
      };

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'],
        description: m['description'],
        amount: m['amount'],
        category: m['category'],
        wallet: m['wallet'],
        date: m['date'],
        source: m['source'] ?? 'manual',
        rawSms: m['raw_sms'],
        createdAt: DateTime.parse(m['created_at']),
      );

  Expense copyWith({
    int? id,
    String? description,
    double? amount,
    String? category,
    String? wallet,
    String? date,
    String? source,
    String? rawSms,
  }) =>
      Expense(
        id: id ?? this.id,
        description: description ?? this.description,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        wallet: wallet ?? this.wallet,
        date: date ?? this.date,
        source: source ?? this.source,
        rawSms: rawSms ?? this.rawSms,
        createdAt: createdAt,
      );
}

class Income {
  final int? id;
  final String source;
  final double amount;
  final String category;
  final String wallet;
  final String date;
  final String? note;
  final DateTime createdAt;

  Income({
    this.id,
    required this.source,
    required this.amount,
    required this.category,
    required this.wallet,
    required this.date,
    this.note,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'source': source,
        'amount': amount,
        'category': category,
        'wallet': wallet,
        'date': date,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };

  factory Income.fromMap(Map<String, dynamic> m) => Income(
        id: m['id'],
        source: m['source'],
        amount: m['amount'],
        category: m['category'],
        wallet: m['wallet'],
        date: m['date'],
        note: m['note'],
        createdAt: DateTime.parse(m['created_at']),
      );
}

class Wallet {
  final String name;
  final double balance;
  final String icon;

  Wallet({required this.name, required this.balance, required this.icon});

  Map<String, dynamic> toMap() => {
        'name': name,
        'balance': balance,
        'icon': icon,
      };

  factory Wallet.fromMap(Map<String, dynamic> m) => Wallet(
        name: m['name'],
        balance: m['balance'],
        icon: m['icon'] ?? '💳',
      );
}

const List<String> kCategories = [
  'Food',
  'Transport',
  'Shopping',
  'Entertainment',
  'Health',
  'Utilities',
  'Rent',
  'Subscriptions',
  'Other',
];

const Map<String, String> kCategoryIcons = {
  'Food': '🍛',
  'Transport': '🚗',
  'Shopping': '🛍️',
  'Entertainment': '🎬',
  'Health': '💊',
  'Utilities': '💡',
  'Rent': '🏠',
  'Subscriptions': '📱',
  'Other': '💸',
};
