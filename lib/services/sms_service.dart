import 'dart:convert';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../models/expense.dart';
import 'database_service.dart';

class SmsService {
  static final SmsService instance = SmsService._();
  SmsService._();

  final SmsQuery _query = SmsQuery();

  // Same key as ai_service.dart — replace YOUR_GEMINI_API_KEY with your actual key
  static const _apiKey = 'YOUR_GEMINI_API_KEY';
  static const _geminiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  Future<bool> hasPermission() async {
    return await Permission.sms.isGranted;
  }

  /// Returns pending SMSes that need user confirmation
  Future<List<PendingSmsExpense>> getPendingTransactions() async {
    final hasPerms = await hasPermission();
    if (!hasPerms) return [];

    try {
      // Get ignored SMS IDs
      final prefs = await SharedPreferences.getInstance();
      final ignored = prefs.getStringList('ignored_sms') ?? [];

      // Get date of last expense in DB to only scan newer messages
      final db = DatabaseService.instance;
      final lastExpenseDate = await db.getLastExpenseDate();

      final messages = await _query.querySms(
        kinds: [SmsQueryKind.inbox],
        count: 200,
      );

      final pending = <PendingSmsExpense>[];

      for (final msg in messages) {
        if (msg.date == null) continue;

        // Skip if older than last expense
        if (lastExpenseDate != null && msg.date!.isBefore(lastExpenseDate)) continue;

        // Skip if already ignored
        final msgId = _msgId(msg);
        if (ignored.contains(msgId)) continue;

        // Skip if already imported
        final existing = await db.getExpenses();
        if (existing.any((e) => e.rawSms == msg.body)) continue;

        // Ask Gemini if this is a bank transaction
        final parsed = await _smartParse(msg.body ?? '', msg.date!);
        if (parsed != null) {
          pending.add(PendingSmsExpense(
            msgId: msgId,
            rawSms: msg.body ?? '',
            date: msg.date!,
            amount: parsed.amount,
            suggestedDescription: parsed.description,
            isDebit: parsed.isDebit,
          ));
        }
      }

      return pending;
    } catch (e) {
      return [];
    }
  }

  /// Use Gemini to parse any SMS — smart detection, no hardcoded senders
  Future<_ParsedTxn?> _smartParse(String smsBody, DateTime date) async {
    if (smsBody.trim().isEmpty) return null;

    // Quick pre-filter — skip obvious non-bank messages fast
    final lower = smsBody.toLowerCase();
    final hasFinancialKeyword = lower.contains('debit') || lower.contains('credit') ||
        lower.contains('paid') || lower.contains('transferred') ||
        lower.contains('upi') || lower.contains('neft') || lower.contains('imps') ||
        lower.contains('a/c') || lower.contains('account') || lower.contains('balance') ||
        lower.contains('withdrawn') || lower.contains('transaction') || lower.contains('bank');

    if (!hasFinancialKeyword) return null;

    try {
      final prompt = '''Analyze this SMS and determine if it's a bank/UPI/financial transaction notification.

SMS: "$smsBody"

If it IS a financial transaction, respond with JSON only (no markdown):
{"is_transaction": true, "is_debit": true/false, "amount": 362.00, "merchant": "Blinkit"}

If it is NOT a financial transaction (OTP, promotional, delivery update, etc.), respond with:
{"is_transaction": false}

Rules:
- is_debit = true if money was SPENT/SENT/DEBITED
- is_debit = false if money was RECEIVED/CREDITED
- amount must be a number (no currency symbols)
- merchant = the shop/person/service the money went to or came from (keep it short, max 3 words)
- If merchant is unclear, use "UPI Payment" for debits or "UPI Credit" for credits''';

      final res = await http.post(
        Uri.parse('$_geminiUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [{'parts': [{'text': prompt}]}],
          'generationConfig': {'temperature': 0.1, 'maxOutputTokens': 100},
        }),
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) return _fallbackParse(smsBody);

      final data = json.decode(res.body);
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString().trim() ?? '';

      // Strip markdown if present
      final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final parsed = json.decode(clean) as Map<String, dynamic>;

      if (parsed['is_transaction'] != true) return null;

      return _ParsedTxn(
        amount: (parsed['amount'] as num).toDouble(),
        description: parsed['merchant']?.toString() ?? (parsed['is_debit'] == true ? 'UPI Payment' : 'UPI Credit'),
        isDebit: parsed['is_debit'] == true,
      );
    } catch (_) {
      // If Gemini fails, fall back to regex
      return _fallbackParse(smsBody);
    }
  }

  /// Rule-based fallback when Gemini is unavailable
  _ParsedTxn? _fallbackParse(String body) {
    final text = body.toLowerCase();

    final hasTransaction = text.contains('debited') || text.contains('credited') ||
        text.contains('upi') || text.contains('neft') || text.contains('imps');
    if (!hasTransaction) return null;

    // Amount patterns
    final amountPatterns = [
      RegExp(r'(?:debited|credited)\s+by\s+([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
      RegExp(r'(?:rs\.?|inr|₹)\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
      RegExp(r'([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:rs\.?|inr|₹)', caseSensitive: false),
      RegExp(r'for\s+([0-9,]+\.[0-9]{2})\b', caseSensitive: false),
    ];

    double? amount;
    for (final p in amountPatterns) {
      final m = p.firstMatch(body);
      if (m != null) {
        amount = double.tryParse(m.group(1)!.replaceAll(',', ''));
        if (amount != null && amount > 0) break;
      }
    }
    if (amount == null) return null;

    final isDebit = !text.contains('credited') && !text.contains('received');

    // SBI "trf to MERCHANT Refno"
    final sbiM = RegExp(r'trf\s+to\s+([A-Za-z0-9\s]+?)\s+(?:refno|ref)', caseSensitive: false).firstMatch(body);
    final desc = sbiM != null ? _title(sbiM.group(1)!) : (isDebit ? 'UPI Payment' : 'UPI Credit');

    return _ParsedTxn(amount: amount, description: desc, isDebit: isDebit);
  }

  String _title(String s) => s.trim().split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');

  String _msgId(SmsMessage msg) {
    return '${msg.date?.millisecondsSinceEpoch}_${(msg.body ?? '').hashCode}';
  }

  /// Permanently ignore an SMS
  Future<void> ignoreSms(String msgId) async {
    final prefs = await SharedPreferences.getInstance();
    final ignored = prefs.getStringList('ignored_sms') ?? [];
    if (!ignored.contains(msgId)) {
      ignored.add(msgId);
      await prefs.setStringList('ignored_sms', ignored);
    }
  }

  /// Confirm and save an SMS as expense
  Future<void> confirmExpense(PendingSmsExpense pending, String description, String category, String wallet) async {
    final db = DatabaseService.instance;
    await db.insertExpense(Expense(
      description: description,
      amount: pending.amount,
      category: category,
      wallet: wallet,
      date: pending.date.toIso8601String().substring(0, 10),
      source: 'sms',
      rawSms: pending.rawSms,
      createdAt: pending.date,
    ));
  }
}

class _ParsedTxn {
  final double amount;
  final String description;
  final bool isDebit;
  _ParsedTxn({required this.amount, required this.description, required this.isDebit});
}

class PendingSmsExpense {
  final String msgId;
  final String rawSms;
  final DateTime date;
  final double amount;
  final String suggestedDescription;
  final bool isDebit;

  PendingSmsExpense({
    required this.msgId,
    required this.rawSms,
    required this.date,
    required this.amount,
    required this.suggestedDescription,
    required this.isDebit,
  });
}
