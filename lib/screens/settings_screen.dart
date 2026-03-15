import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import '../services/app_state.dart';
import '../services/notification_service.dart';
import '../models/expense.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Monthly Budget', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _BudgetEditor(state: state, fmt: fmt),
            const SizedBox(height: 28),

            const Text('Wallet Balances', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...state.wallets.map((w) => _WalletEditor(wallet: w, state: state, fmt: fmt)),
            const SizedBox(height: 28),

            const Text('SMS Import', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _SectionCard(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Scans your inbox for bank messages and lets you review before adding.',
                    style: TextStyle(color: Color(0xFF9999AA), fontSize: 13)),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(
                  onPressed: () async {
                    final granted = await state.requestSmsPermission();
                    if (!granted && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('SMS permission denied')));
                      return;
                    }
                    if (context.mounted) {
                      final count = await state.importSmsTransactions();
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(count > 0 ? '$count transactions found — check SMS Review' : 'No new transactions found'),
                        backgroundColor: count > 0 ? const Color(0xFF2ED573) : const Color(0xFF6B6B88),
                      ));
                    }
                  },
                  icon: const Icon(Icons.mark_chat_unread_rounded, color: Colors.white),
                  label: const Text('Scan SMS', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C6AF7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            )),
            const SizedBox(height: 28),

            const Text('Import from PC App', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _SectionCard(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Export JSON from the BrokeNoMore PC app and pick it here to sync your expenses.',
                    style: TextStyle(color: Color(0xFF9999AA), fontSize: 13)),
                const SizedBox(height: 4),
                const Text('PC App → Export → Save JSON → Import here',
                    style: TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(
                  onPressed: () => _importFromPc(context, state),
                  icon: const Icon(Icons.upload_file_rounded, color: Colors.white),
                  label: const Text('Pick JSON File', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF36D9C4).withOpacity(0.85),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            )),
            const SizedBox(height: 28),

            const Text('Notifications', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _SectionCard(child: Column(
              children: [
                _NotifRow(
                  icon: '🦉',
                  title: 'Daily reminder',
                  subtitle: 'At 10 PM if no expense logged today',
                  prefKey: 'notif_daily',
                ),
                const Divider(color: Color(0xFF1E1E30), height: 1),
                _NotifRow(
                  icon: '📊',
                  title: 'Weekly summary',
                  subtitle: 'Every Sunday at 10 PM',
                  prefKey: 'notif_weekly',
                ),
              ],
            )),
            const SizedBox(height: 28),

            const Text('Danger Zone', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFFFF4757))),
            const SizedBox(height: 12),
            _SectionCard(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Wipes all expenses, income and resets wallet balances to zero. This cannot be undone.',
                    style: TextStyle(color: Color(0xFF9999AA), fontSize: 13)),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(
                  onPressed: () => _confirmReset(context, state),
                  icon: const Icon(Icons.delete_forever_rounded, color: Colors.white),
                  label: const Text('Reset All Data', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF4757),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
              ],
            )),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, AppState state) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF13131F),
        title: const Text('Reset all data?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This will delete every expense, income entry and zero out all wallet balances. There is no undo.',
          style: TextStyle(color: Color(0xFF9999AA)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF6B6B88))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF4757)),
            child: const Text('Yes, Reset', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await state.resetAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All data reset.'), backgroundColor: Color(0xFFFF4757)),
        );
      }
    }
  }

  Future<void> _importFromPc(BuildContext context, AppState state) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.isEmpty) return;

      final file = File(result.files.single.path!);
      final raw = await file.readAsString();
      final data = json.decode(raw) as Map<String, dynamic>;

      int imported = 0;
      if (data['expenses'] is List) {
        for (final e in data['expenses'] as List) {
          try {
            await state.addExpense(Expense(
              description: e['description']?.toString() ?? 'Import',
              amount: (e['amount'] as num).toDouble(),
              category: e['category']?.toString() ?? 'Other',
              wallet: e['wallet']?.toString() ?? 'Cash',
              date: e['date']?.toString() ?? DateTime.now().toIso8601String().substring(0, 10),
              source: 'import',
              createdAt: e['created_at'] != null
                  ? DateTime.tryParse(e['created_at'].toString()) ?? DateTime.now()
                  : DateTime.now(),
            ));
            imported++;
          } catch (_) {}
        }
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(imported > 0 ? '✓ Imported $imported expenses from PC' : 'No expenses found in file'),
          backgroundColor: imported > 0 ? const Color(0xFF2ED573) : const Color(0xFF6B6B88),
        ));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to read file: $e'),
          backgroundColor: const Color(0xFFFF4757),
        ));
      }
    }
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF1E1E30)),
    ),
    child: child,
  );
}

class _NotifRow extends StatefulWidget {
  final String icon, title, subtitle, prefKey;
  const _NotifRow({required this.icon, required this.title, required this.subtitle, required this.prefKey});

  @override
  State<_NotifRow> createState() => _NotifRowState();
}

class _NotifRowState extends State<_NotifRow> {
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _enabled = prefs.getBool(widget.prefKey) ?? true);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Text(widget.icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
            Text(widget.subtitle, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
          ],
        )),
        Switch(
          value: _enabled,
          activeColor: const Color(0xFF7C6AF7),
          onChanged: (val) async {
            setState(() => _enabled = val);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool(widget.prefKey, val);
            if (val) {
              await NotificationService.instance.init();
            } else {
              await NotificationService.instance.cancelAll();
            }
          },
        ),
      ],
    ),
  );
}

class _BudgetEditor extends StatefulWidget {
  final AppState state;
  final NumberFormat fmt;
  const _BudgetEditor({required this.state, required this.fmt});

  @override
  State<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends State<_BudgetEditor> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.state.budget.toStringAsFixed(0));
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF1E1E30)),
    ),
    child: Row(children: [
      Expanded(child: TextField(
        controller: _ctrl,
        keyboardType: TextInputType.number,
        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
        decoration: const InputDecoration(
          prefixText: '₹ ',
          prefixStyle: TextStyle(color: Color(0xFF7C6AF7), fontSize: 18, fontWeight: FontWeight.w700),
          border: InputBorder.none,
        ),
      )),
      ElevatedButton(
        onPressed: () async {
          final val = double.tryParse(_ctrl.text);
          if (val != null && val > 0) {
            await widget.state.setBudget(val);
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Budget updated!'), backgroundColor: Color(0xFF2ED573)));
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7C6AF7),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: const Text('Set', style: TextStyle(color: Colors.white)),
      ),
    ]),
  );
}

class _WalletEditor extends StatefulWidget {
  final dynamic wallet;
  final AppState state;
  final NumberFormat fmt;
  const _WalletEditor({required this.wallet, required this.state, required this.fmt});

  @override
  State<_WalletEditor> createState() => _WalletEditorState();
}

class _WalletEditorState extends State<_WalletEditor> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.wallet.balance.toStringAsFixed(0));
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF1E1E30)),
    ),
    child: Row(children: [
      Text(widget.wallet.icon, style: const TextStyle(fontSize: 20)),
      const SizedBox(width: 12),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.wallet.name, style: const TextStyle(fontWeight: FontWeight.w500)),
          TextField(
            controller: _ctrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Color(0xFF7C6AF7), fontWeight: FontWeight.w700),
            decoration: const InputDecoration(
              prefixText: '₹ ',
              prefixStyle: TextStyle(color: Color(0xFF6B6B88)),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
            onSubmitted: (val) async {
              final balance = double.tryParse(val);
              if (balance != null) await widget.state.updateWalletBalance(widget.wallet.name, balance);
            },
          ),
        ],
      )),
      IconButton(
        icon: const Icon(Icons.check_rounded, color: Color(0xFF2ED573)),
        onPressed: () async {
          final balance = double.tryParse(_ctrl.text);
          if (balance != null) {
            await widget.state.updateWalletBalance(widget.wallet.name, balance);
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${widget.wallet.name} updated!'), backgroundColor: const Color(0xFF2ED573)));
          }
        },
      ),
    ]),
  );
}
