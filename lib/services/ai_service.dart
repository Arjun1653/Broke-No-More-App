import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  static final AiService instance = AiService._();
  AiService._();

  // Replace with your Gemini API key from aistudio.google.com
  static const _apiKey = 'AIzaSyBu3p8zWVds-1v6o8iBqWsgOiYas-FZ2do';
  static const _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  Future<String?> _ask(String prompt, {double temperature = 0.9, int maxTokens = 200}) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {'parts': [{'text': prompt}]}
          ],
          'generationConfig': {
            'temperature': temperature,
            'maxOutputTokens': maxTokens,
          },
        }),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        return data['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString().trim();
      }
    } catch (_) {}
    return null;
  }

  /// Generates a sarcastic desi mascot reaction
  Future<String?> mascotReaction({
    required String action,        // 'expense_added', 'income_added', 'page_open'
    required double monthSpent,
    required double budget,
    required double balance,
    String? description,
    String? category,
    double? amount,
  }) async {
    final pct = budget > 0 ? (monthSpent / budget * 100).toStringAsFixed(0) : '?';
    final amountStr = amount != null ? '₹${amount.toStringAsFixed(0)}' : '';
    final desc = description ?? '';
    final cat = category ?? '';

    String context = '';
    if (action == 'expense_added') {
      context = 'User just spent $amountStr on "$desc" (category: $cat). They have spent ₹${monthSpent.toStringAsFixed(0)} of their ₹${budget.toStringAsFixed(0)} monthly budget ($pct%).';
    } else if (action == 'income_added') {
      context = 'User just added income of $amountStr. Total balance is ₹${balance.toStringAsFixed(0)}.';
    } else {
      context = 'User opened the app. They have spent ₹${monthSpent.toStringAsFixed(0)} of ₹${budget.toStringAsFixed(0)} budget ($pct% used). Balance: ₹${balance.toStringAsFixed(0)}.';
    }

    final prompt = '''You are Paisa, a sarcastic but lovable Indian owl mascot for a personal finance app called BrokeNoMore. 
You speak in a mix of casual English and Hindi/Marathi slang. You are funny, slightly judgy, but ultimately supportive.
React to this situation in ONE short sentence (max 12 words). Be witty and desi.

Situation: $context

Examples of your style:
- "Bhai, Swiggy phir se? Ghar ka khana exists, you know."
- "Wah! Paisa aaya! Ab mat udao please."
- "₹500 on chai? Bro I am concerned."
- "Budget 90% gone and it's only the 15th. Classic."
- "Arre, shopping again? Wallet ro raha hai."

Your reaction (one sentence only, no quotes):''';

    return await _ask(prompt, temperature: 0.95, maxTokens: 60);
  }

  /// Categorizes an expense description
  Future<String?> categorize(String description, double amount) async {
    final prompt = '''Categorize this expense into exactly ONE of these categories:
Food, Transport, Shopping, Entertainment, Health, Utilities, Rent, Subscriptions, Other

Expense: "$description" (₹${amount.toStringAsFixed(0)})

Reply with only the category name, nothing else.''';

    return await _ask(prompt, temperature: 0.1, maxTokens: 10);
  }

  bool get isConfigured => _apiKey != 'YOUR_GEMINI_API_KEY';
}
