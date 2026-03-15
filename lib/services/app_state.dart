import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import 'database_service.dart';
import 'categorizer_service.dart';
import 'sms_service.dart';
import 'notification_service.dart';

class AppState extends ChangeNotifier {
  final _db = DatabaseService.instance;
  final _cat = CategorizerService.instance;
  final _sms = SmsService.instance;

  List<Expense> _expenses = [];
  List<Income> _income = [];
  List<Wallet> _wallets = [];
  double _budget = 30000;
  bool _loading = false;
  String _currentMonth = '';

  List<Expense> get expenses => _expenses;
  List<Income> get income => _income;
  List<Wallet> get wallets => _wallets;
  double get budget => _budget;
  bool get loading => _loading;
  String get currentMonth => _currentMonth;

  double get totalBalance => _wallets.fold(0, (s, w) => s + w.balance);
  double get monthSpent => _expenses.fold(0, (s, e) => s + e.amount);
  double get monthIncome => _income.fold(0, (s, i) => s + i.amount);
  double get remaining => budget - monthSpent;

  int get daysLeftInMonth {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return lastDay - now.day;
  }

  double get dailyAllowed {
    final days = daysLeftInMonth;
    if (days <= 0) return 0;
    return remaining / days;
  }

  double get projectedSpend {
    final now = DateTime.now();
    if (now.day == 0) return 0;
    final avgDaily = monthSpent / now.day;
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return avgDaily * lastDay;
  }

  Map<String, double> get categoryBreakdown {
    final map = <String, double>{};
    for (final e in _expenses) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  int get habitScore {
    if (budget <= 0) return 50;
    final ratio = monthSpent / budget;
    if (ratio <= 0.5) return 95;
    if (ratio <= 0.7) return 80;
    if (ratio <= 0.85) return 65;
    if (ratio <= 1.0) return 45;
    return 20;
  }

  Future<void> init() async {
    _currentMonth = DateTime.now().toIso8601String().substring(0, 7);
    await refresh();
  }

  Future<void> refresh() async {
    _loading = true;
    notifyListeners();

    _expenses = await _db.getExpenses(month: _currentMonth);
    _income = await _db.getIncome(month: _currentMonth);
    _wallets = await _db.getWallets();
    _budget = await _db.getBudget(_currentMonth);

    _loading = false;
    notifyListeners();
  }

  Future<void> addExpense(Expense e) async {
    await _db.insertExpense(e);
    await NotificationService.instance.onExpenseAdded();
    await refresh();
  }

  Future<void> deleteExpense(int id, String wallet, double amount) async {
    await _db.deleteExpense(id, wallet, amount);
    await refresh();
  }

  Future<void> resetAllData() async {
    await _db.resetAllData();
    await refresh();
  }

  Future<void> updateExpense(Expense e) async {
    await _db.updateExpense(e);
    await refresh();
  }

  Future<void> addIncome(Income i) async {
    await _db.insertIncome(i);
    await refresh();
  }

  Future<void> deleteIncome(int id, String wallet, double amount) async {
    await _db.deleteIncome(id, wallet, amount);
    await refresh();
  }

  Future<void> updateWalletBalance(String name, double balance) async {
    await _db.updateWalletBalance(name, balance);
    await refresh();
  }

  Future<void> setBudget(double amount) async {
    await _db.setBudget(_currentMonth, amount);
    _budget = amount;
    notifyListeners();
  }

  String categorize(String desc, double amount) {
    return _cat.categorize(desc, amount);
  }

  /// Legacy auto-import — kept for settings screen sync button
  Future<int> importSmsTransactions() async {
    final pending = await _sms.getPendingTransactions();
    return pending.length; // returns count of pending, not auto-imported
  }

  /// Returns pending SMS transactions waiting for user confirmation
  Future<List<PendingSmsExpense>> getPendingSmsTransactions() async {
    return await _sms.getPendingTransactions();
  }

  /// User confirmed an SMS expense — save it
  Future<void> confirmSmsExpense(PendingSmsExpense pending, String description, String category, String wallet) async {
    await _sms.confirmExpense(pending, description, category, wallet);
    await NotificationService.instance.onExpenseAdded();
    await refresh();
  }

  /// User ignored an SMS — never show again
  Future<void> ignoreSms(String msgId) async {
    await _sms.ignoreSms(msgId);
  }

  Future<bool> requestSmsPermission() async {
    return await _sms.requestPermission();
  }

  Future<bool> hasSmsPermission() async {
    return await _sms.hasPermission();
  }

  void setMonth(String month) {
    _currentMonth = month;
    refresh();
  }
}
