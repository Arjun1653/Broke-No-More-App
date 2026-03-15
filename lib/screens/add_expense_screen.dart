import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../models/expense.dart';

class AddExpenseSheet extends StatefulWidget {
  final void Function(String desc, String cat, double amount)? onSaved;
  const AddExpenseSheet({super.key, this.onSaved});

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String _category = 'Other';
  String _wallet = 'Cash';
  String _date = DateTime.now().toIso8601String().substring(0, 10);
  bool _saving = false;
  bool _categoryAutoDetected = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _onDescChanged(String val) {
    if (val.length > 3) {
      final state = context.read<AppState>();
      final amount = double.tryParse(_amountCtrl.text) ?? 0;
      final cat = state.categorize(val, amount);
      setState(() {
        _category = cat;
        _categoryAutoDetected = true;
      });
    }
  }

  Future<void> _save() async {
    final desc = _descCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim());

    if (desc.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields'), backgroundColor: Color(0xFFFF4757)),
      );
      return;
    }

    setState(() => _saving = true);
    await context.read<AppState>().addExpense(Expense(
      description: desc,
      amount: amount,
      category: _category,
      wallet: _wallet,
      date: _date,
    ));

    widget.onSaved?.call(desc, _category, amount);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final walletNames = state.wallets.map((w) => w.name).toList();

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F0F1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF2A2A3A), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          const Text('Add Expense', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),

          // Description
          _Field(
            label: 'What did you spend on?',
            controller: _descCtrl,
            hint: 'e.g. Petrol for bike, Lunch at canteen',
            onChanged: _onDescChanged,
          ),
          const SizedBox(height: 12),

          // Amount
          _Field(
            label: 'Amount (₹)',
            controller: _amountCtrl,
            hint: '0',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),

          // Category
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Category', style: TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
                        if (_categoryAutoDetected) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A2A1A),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0xFF2ED573), width: 0.5),
                            ),
                            child: const Text('✦ auto', style: TextStyle(color: Color(0xFF2ED573), fontSize: 10)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    _Dropdown(
                      value: _category,
                      items: kCategories,
                      onChanged: (v) => setState(() { _category = v!; _categoryAutoDetected = false; }),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Wallet', style: TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
                    const SizedBox(height: 6),
                    _Dropdown(
                      value: walletNames.contains(_wallet) ? _wallet : walletNames.first,
                      items: walletNames,
                      onChanged: (v) => setState(() => _wallet = v!),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Date
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.parse(_date),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
                builder: (ctx, child) => Theme(
                  data: ThemeData.dark().copyWith(colorScheme: const ColorScheme.dark(primary: Color(0xFF7C6AF7))),
                  child: child!,
                ),
              );
              if (picked != null) setState(() => _date = picked.toIso8601String().substring(0, 10));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF13131F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1E1E30)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 16, color: Color(0xFF6B6B88)),
                  const SizedBox(width: 8),
                  Text(_date, style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Save button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C6AF7),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Save Expense', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label, hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final Function(String)? onChanged;

  const _Field({required this.label, required this.controller, required this.hint, this.keyboardType, this.onChanged});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            onChanged: onChanged,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF3A3A4A)),
              filled: true,
              fillColor: const Color(0xFF13131F),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1E1E30))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1E1E30))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7C6AF7))),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ],
      );
}

class _Dropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final Function(String?) onChanged;

  const _Dropdown({required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF13131F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1E1E30)),
        ),
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF13131F),
          underline: const SizedBox(),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
          onChanged: onChanged,
        ),
      );
}
