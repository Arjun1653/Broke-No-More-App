import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../services/app_state.dart';
import '../models/expense.dart';
import 'sms_review_screen.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    final grouped = <String, List<Expense>>{};
    for (final e in state.expenses) {
      grouped.putIfAbsent(e.date, () => []).add(e);
    }
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.mark_chat_unread_rounded),
            tooltip: 'Review SMS',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SmsReviewScreen()),
            ),
          ),
        ],
      ),
      body: state.expenses.isEmpty
          ? const Center(child: Text('No expenses yet.\nTap + to add one.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B6B88))))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: dates.length,
              itemBuilder: (ctx, i) {
                final date = dates[i];
                final dayExpenses = grouped[date]!;
                final dayTotal = dayExpenses.fold(0.0, (s, e) => s + e.amount);
                final parsedDate = DateTime.parse(date);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(DateFormat('EEE, d MMM').format(parsedDate),
                              style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12, fontWeight: FontWeight.w600)),
                          Text(fmt.format(dayTotal),
                              style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
                        ],
                      ),
                    ),
                    ...dayExpenses.map((e) => _SlidableExpenseRow(expense: e, fmt: fmt)),
                  ],
                );
              },
            ),
    );
  }
}

class _SlidableExpenseRow extends StatelessWidget {
  final Expense expense;
  final NumberFormat fmt;
  const _SlidableExpenseRow({required this.expense, required this.fmt});

  void _showEditSheet(BuildContext context) {
    final descCtrl = TextEditingController(text: expense.description);
    final amountCtrl = TextEditingController(text: expense.amount.toStringAsFixed(0));
    String category = expense.category;
    String wallet = expense.wallet;
    String date = expense.date;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final state = ctx.read<AppState>();
          final walletNames = state.wallets.map((w) => w.name).toList();
          if (!walletNames.contains(wallet)) wallet = walletNames.isNotEmpty ? walletNames.first : 'Cash';

          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFF0F0F1A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF2A2A3A), borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),
                const Text('Edit Expense', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                _buildField('Description', descCtrl),
                const SizedBox(height: 12),
                _buildField('Amount (₹)', amountCtrl, keyboard: TextInputType.number),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Category', style: TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
                        const SizedBox(height: 6),
                        _buildDropdown(category, kCategories, (v) => setS(() => category = v!)),
                      ],
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Wallet', style: TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
                        const SizedBox(height: 6),
                        _buildDropdown(wallet, walletNames, (v) => setS(() => wallet = v!)),
                      ],
                    )),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final desc = descCtrl.text.trim();
                      final amount = double.tryParse(amountCtrl.text.trim());
                      if (desc.isEmpty || amount == null || amount <= 0) return;
                      await ctx.read<AppState>().updateExpense(
                        expense.copyWith(description: desc, amount: amount, category: category, wallet: wallet),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C6AF7),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildField(String hint, TextEditingController ctrl, {TextInputType? keyboard}) =>
    TextField(
      controller: ctrl,
      keyboardType: keyboard,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF3A3A4A)),
        filled: true, fillColor: const Color(0xFF13131F),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1E1E30))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1E1E30))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7C6AF7))),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );

  Widget _buildDropdown(String value, List<String> items, Function(String?) onChanged) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF13131F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E1E30)),
      ),
      child: DropdownButton<String>(
        value: items.contains(value) ? value : items.first,
        isExpanded: true,
        dropdownColor: const Color(0xFF13131F),
        underline: const SizedBox(),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
        onChanged: onChanged,
      ),
    );

  @override
  Widget build(BuildContext context) {
    final icon = kCategoryIcons[expense.category] ?? '💸';

    return Slidable(
      key: ValueKey(expense.id),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _showEditSheet(context),
            backgroundColor: const Color(0xFF7C6AF7),
            foregroundColor: Colors.white,
            icon: Icons.edit_rounded,
            label: 'Edit',
            borderRadius: BorderRadius.circular(12),
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          SlidableAction(
            onPressed: (_) async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  backgroundColor: const Color(0xFF13131F),
                  title: const Text('Delete expense?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Color(0xFFFF4757)))),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await context.read<AppState>().deleteExpense(expense.id!, expense.wallet, expense.amount);
              }
            },
            backgroundColor: const Color(0xFFFF4757),
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Delete',
            borderRadius: BorderRadius.circular(12),
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF13131F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1E1E30)),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: const Color(0xFF1A1A2E), borderRadius: BorderRadius.circular(10)),
              child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(expense.description, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${expense.category} · ${expense.wallet}${expense.source == 'sms' ? ' · 📲' : ''}',
                      style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
                ],
              ),
            ),
            Text(fmt.format(expense.amount),
                style: const TextStyle(color: Color(0xFFFF6B6B), fontWeight: FontWeight.w700, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

const kCategoryIcons = {
  'Food': '🍛', 'Transport': '🚗', 'Shopping': '🛍️',
  'Entertainment': '🎬', 'Health': '💊', 'Utilities': '💡',
  'Rent': '🏠', 'Subscriptions': '📱', 'Other': '💸',
};
