import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../services/sms_service.dart';
import '../services/categorizer_service.dart';
import '../models/expense.dart';

class SmsReviewScreen extends StatefulWidget {
  const SmsReviewScreen({super.key});

  @override
  State<SmsReviewScreen> createState() => _SmsReviewScreenState();
}

class _SmsReviewScreenState extends State<SmsReviewScreen> {
  List<PendingSmsExpense> _pending = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final state = context.read<AppState>();
    final pending = await state.getPendingSmsTransactions();
    setState(() { _pending = pending; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SMS Review'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Color(0xFF7C6AF7)),
                  SizedBox(height: 16),
                  Text('Scanning messages...', style: TextStyle(color: Color(0xFF6B6B88))),
                ],
              ),
            )
          : _pending.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🦉', style: TextStyle(fontSize: 48)),
                      SizedBox(height: 12),
                      Text('No new transactions found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      SizedBox(height: 4),
                      Text('All caught up!', style: TextStyle(color: Color(0xFF6B6B88))),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _pending.length,
                  itemBuilder: (_, i) => _SmsCard(
                    pending: _pending[i],
                    onConfirmed: () => setState(() => _pending.removeAt(i)),
                    onIgnored: () => setState(() => _pending.removeAt(i)),
                  ),
                ),
    );
  }
}

class _SmsCard extends StatefulWidget {
  final PendingSmsExpense pending;
  final VoidCallback onConfirmed;
  final VoidCallback onIgnored;
  const _SmsCard({required this.pending, required this.onConfirmed, required this.onIgnored});

  @override
  State<_SmsCard> createState() => _SmsCardState();
}

class _SmsCardState extends State<_SmsCard> {
  late TextEditingController _descCtrl;
  late String _category;
  String _wallet = 'UPI';
  bool _expanded = false;
  bool _saving = false;

  final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _descCtrl = TextEditingController(text: widget.pending.suggestedDescription);
    _category = CategorizerService.instance.categorize(
      widget.pending.suggestedDescription,
      widget.pending.amount,
    );
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final state = context.read<AppState>();
    await state.confirmSmsExpense(widget.pending, _descCtrl.text.trim().isEmpty ? widget.pending.suggestedDescription : _descCtrl.text.trim(), _category, _wallet);
    if (mounted) widget.onConfirmed();
  }

  Future<void> _ignore() async {
    final state = context.read<AppState>();
    await state.ignoreSms(widget.pending.msgId);
    widget.onIgnored();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final walletNames = state.wallets.map((w) => w.name).toList();
    if (!walletNames.contains(_wallet)) _wallet = walletNames.isNotEmpty ? walletNames.first : 'UPI';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF13131F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF7C6AF7).withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C6AF7).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('📲 SMS Detected', style: TextStyle(color: Color(0xFF7C6AF7), fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const Spacer(),
                Text(
                  DateFormat('d MMM').format(widget.pending.date),
                  style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12),
                ),
              ],
            ),
          ),

          // Amount
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              fmt.format(widget.pending.amount),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFFFF6B6B)),
            ),
          ),

          // Raw SMS (expandable)
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('View SMS ', style: TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
                      Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: const Color(0xFF6B6B88), size: 16),
                    ],
                  ),
                  if (_expanded) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0A14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(widget.pending.rawSms, style: const TextStyle(color: Color(0xFF9999AA), fontSize: 11, height: 1.5)),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Edit fields
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Description', style: TextStyle(color: Color(0xFF9999AA), fontSize: 11)),
                const SizedBox(height: 4),
                TextField(
                  controller: _descCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFF0A0A14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF1E1E30))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF1E1E30))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF7C6AF7))),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Category', style: TextStyle(color: Color(0xFF9999AA), fontSize: 11)),
                          const SizedBox(height: 4),
                          _Dropdown(value: _category, items: kCategories, onChanged: (v) => setState(() => _category = v!)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Wallet', style: TextStyle(color: Color(0xFF9999AA), fontSize: 11)),
                          const SizedBox(height: 4),
                          _Dropdown(value: _wallet, items: walletNames, onChanged: (v) => setState(() => _wallet = v!)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _ignore,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF3A3A4A)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Ignore Forever', style: TextStyle(color: Color(0xFF6B6B88))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _confirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C6AF7),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Add as Expense ✓', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final Function(String?) onChanged;
  const _Dropdown({required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: const Color(0xFF0A0A14),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFF1E1E30)),
    ),
    child: DropdownButton<String>(
      value: items.contains(value) ? value : items.first,
      isExpanded: true,
      dropdownColor: const Color(0xFF13131F),
      underline: const SizedBox(),
      style: const TextStyle(color: Colors.white, fontSize: 13),
      items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
      onChanged: onChanged,
    ),
  );
}
