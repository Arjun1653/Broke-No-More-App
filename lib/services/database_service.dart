import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/expense.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _db;

  DatabaseService._init();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB('broke_no_more.db');
    return _db!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        wallet TEXT NOT NULL,
        date TEXT NOT NULL,
        source TEXT DEFAULT 'manual',
        raw_sms TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE income (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        source TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        wallet TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE wallets (
        name TEXT PRIMARY KEY,
        balance REAL NOT NULL DEFAULT 0,
        icon TEXT DEFAULT '💳'
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        month TEXT PRIMARY KEY,
        amount REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE subscriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        billing_day INTEGER NOT NULL,
        category TEXT DEFAULT 'Subscriptions',
        active INTEGER DEFAULT 1
      )
    ''');

    // Default wallets
    await db.insert('wallets', {'name': 'Cash', 'balance': 0, 'icon': '💵'});
    await db.insert('wallets', {'name': 'UPI', 'balance': 0, 'icon': '📲'});
    await db.insert('wallets', {'name': 'Bank', 'balance': 0, 'icon': '🏦'});
    await db.insert('wallets', {'name': 'Credit Card', 'balance': 0, 'icon': '💳'});

    // Default budget
    final month = DateTime.now().toIso8601String().substring(0, 7);
    await db.insert('budgets', {'month': month, 'amount': 30000});
  }

  // ── EXPENSES ────────────────────────────────────────────────────────────────

  Future<int> insertExpense(Expense e) async {
    final db = await database;
    final id = await db.insert('expenses', e.toMap()..remove('id'));

    // Deduct from wallet
    await db.rawUpdate(
      'UPDATE wallets SET balance = balance - ? WHERE name = ?',
      [e.amount, e.wallet],
    );
    return id;
  }

  Future<List<Expense>> getExpenses({String? month}) async {
    final db = await database;
    List<Map<String, dynamic>> rows;
    if (month != null) {
      rows = await db.query('expenses',
          where: 'date LIKE ?',
          whereArgs: ['$month%'],
          orderBy: 'date DESC, created_at DESC');
    } else {
      rows = await db.query('expenses', orderBy: 'date DESC, created_at DESC');
    }
    return rows.map((r) => Expense.fromMap(r)).toList();
  }

  Future<void> deleteExpense(int id, String wallet, double amount) async {
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
    await db.rawUpdate(
      'UPDATE wallets SET balance = balance + ? WHERE name = ?',
      [amount, wallet],
    );
  }

  Future<void> updateExpense(Expense e) async {
    final db = await database;
    // Get old expense to reverse wallet change
    final old = await db.query('expenses', where: 'id = ?', whereArgs: [e.id]);
    if (old.isNotEmpty) {
      final oldExp = Expense.fromMap(old.first);
      // Reverse old deduction
      await db.rawUpdate(
        'UPDATE wallets SET balance = balance + ? WHERE name = ?',
        [oldExp.amount, oldExp.wallet],
      );
      // Apply new deduction
      await db.rawUpdate(
        'UPDATE wallets SET balance = balance - ? WHERE name = ?',
        [e.amount, e.wallet],
      );
    }
    await db.update('expenses', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
  }

  // ── INCOME ──────────────────────────────────────────────────────────────────

  Future<int> insertIncome(Income inc) async {
    final db = await database;
    final id = await db.insert('income', inc.toMap()..remove('id'));
    await db.rawUpdate(
      'UPDATE wallets SET balance = balance + ? WHERE name = ?',
      [inc.amount, inc.wallet],
    );
    return id;
  }

  Future<List<Income>> getIncome({String? month}) async {
    final db = await database;
    List<Map<String, dynamic>> rows;
    if (month != null) {
      rows = await db.query('income',
          where: 'date LIKE ?',
          whereArgs: ['$month%'],
          orderBy: 'date DESC');
    } else {
      rows = await db.query('income', orderBy: 'date DESC');
    }
    return rows.map((r) => Income.fromMap(r)).toList();
  }

  Future<void> deleteIncome(int id, String wallet, double amount) async {
    final db = await database;
    await db.delete('income', where: 'id = ?', whereArgs: [id]);
    await db.rawUpdate(
      'UPDATE wallets SET balance = balance - ? WHERE name = ?',
      [amount, wallet],
    );
  }

  // ── WALLETS ─────────────────────────────────────────────────────────────────

  Future<List<Wallet>> getWallets() async {
    final db = await database;
    final rows = await db.query('wallets');
    return rows.map((r) => Wallet.fromMap(r)).toList();
  }

  Future<void> updateWalletBalance(String name, double balance) async {
    final db = await database;
    await db.update('wallets', {'balance': balance},
        where: 'name = ?', whereArgs: [name]);
  }

  Future<double> getTotalBalance() async {
    final db = await database;
    final result = await db.rawQuery('SELECT SUM(balance) as total FROM wallets');
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  // ── BUDGET ──────────────────────────────────────────────────────────────────

  Future<double> getBudget(String month) async {
    final db = await database;
    final rows = await db.query('budgets', where: 'month = ?', whereArgs: [month]);
    if (rows.isEmpty) return 30000;
    return (rows.first['amount'] as num).toDouble();
  }

  Future<void> setBudget(String month, double amount) async {
    final db = await database;
    await db.insert(
      'budgets',
      {'month': month, 'amount': amount},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ── STATS ───────────────────────────────────────────────────────────────────

  Future<double> getMonthSpent(String month) async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT SUM(amount) as total FROM expenses WHERE date LIKE ?',
        ['$month%']);
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<double> getMonthIncome(String month) async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT SUM(amount) as total FROM income WHERE date LIKE ?',
        ['$month%']);
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<Map<String, double>> getCategoryBreakdown(String month) async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT category, SUM(amount) as total FROM expenses WHERE date LIKE ? GROUP BY category',
        ['$month%']);
    return {for (var r in rows) r['category'] as String: (r['total'] as num).toDouble()};
  }

  Future<Map<String, double>> getDailySpending(String month) async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT date, SUM(amount) as total FROM expenses WHERE date LIKE ? GROUP BY date ORDER BY date',
        ['$month%']);
    return {for (var r in rows) r['date'] as String: (r['total'] as num).toDouble()};
  }

  Future<void> resetAllData() async {
    final db = await database;
    await db.delete('expenses');
    await db.delete('income');
    await db.delete('budgets');
    // Zero out all wallet balances
    await db.execute('UPDATE wallets SET balance = 0');
  }

  /// Returns the created_at datetime of the most recent expense
  Future<DateTime?> getLastExpenseDate() async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT created_at FROM expenses ORDER BY created_at DESC LIMIT 1');
    if (result.isEmpty) return null;
    final raw = result.first['created_at'] as String?;
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }
}
