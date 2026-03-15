import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../services/app_state.dart';
import '../widgets/paisa_owl.dart';
import 'dashboard_screen.dart';
import 'expenses_screen.dart';
import 'add_expense_screen.dart';
import 'insights_screen.dart';
import 'challenges_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final _owlKey = GlobalKey<PaisaOwlState>();

  final List<Widget> _screens = const [
    DashboardScreen(),
    ExpensesScreen(),
    SizedBox(), // FAB placeholder
    InsightsScreen(),
    _MoreScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _checkSmsPermission();
  }

  Future<void> _checkSmsPermission() async {
    final state = context.read<AppState>();
    final has = await state.hasSmsPermission();
    if (!has && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      _showSmsPermissionDialog();
    } else if (has) {
      await state.importSmsTransactions();
    }
  }

  void _showSmsPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF13131F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Auto-track UPI? 📲', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text(
          'Allow BrokeNoMore to read your bank SMSes to automatically detect UPI transactions.\n\nNo data leaves your phone.',
          style: TextStyle(color: Color(0xFF9999AA)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Not now', style: TextStyle(color: Color(0xFF6B6B88))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C6AF7),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              final state = context.read<AppState>();
              final granted = await state.requestSmsPermission();
              if (granted && mounted) {
                final count = await state.importSmsTransactions();
                if (count > 0 && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Imported $count UPI transactions 🎉'),
                    backgroundColor: const Color(0xFF2ED573),
                  ));
                }
              }
            },
            child: const Text('Allow', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _openAddExpense() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddExpenseSheet(
        onSaved: (desc, cat, amount) {
          _owlKey.currentState?.react('expense_added', desc: desc, cat: cat, amount: amount);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex == 2 ? 0 : _currentIndex,
            children: _screens,
          ),
          PaisaOwl(key: _owlKey),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddExpense,
        backgroundColor: const Color(0xFF7C6AF7),
        elevation: 4,
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: const Color(0xFF0F0F1A),
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(icon: Icons.home_rounded,         label: 'Home',     index: 0, current: _currentIndex, onTap: (i) => setState(() => _currentIndex = i)),
            _NavItem(icon: Icons.receipt_long_rounded, label: 'Expenses', index: 1, current: _currentIndex, onTap: (i) => setState(() => _currentIndex = i)),
            const SizedBox(width: 48),
            _NavItem(icon: Icons.bar_chart_rounded,    label: 'Insights', index: 3, current: _currentIndex, onTap: (i) => setState(() => _currentIndex = i)),
            _NavItem(icon: Icons.grid_view_rounded,    label: 'More',     index: 4, current: _currentIndex, onTap: (i) => setState(() => _currentIndex = i)),
          ],
        ),
      ),
    );
  }
}

// "More" screen — hub for Challenges, Settings, Income
class _MoreScreen extends StatelessWidget {
  const _MoreScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _MoreTile(
            icon: Icons.emoji_events_rounded,
            color: const Color(0xFFFFC94A),
            title: 'Challenges & Streaks',
            subtitle: 'Track your spending habits',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChallengesScreen())),
          ),
          _MoreTile(
            icon: Icons.arrow_downward_rounded,
            color: const Color(0xFF2ED573),
            title: 'Income',
            subtitle: 'Add and view your income',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomeScreen())),
          ),
          _MoreTile(
            icon: Icons.account_balance_wallet_rounded,
            color: const Color(0xFF36D9C4),
            title: 'Wallets',
            subtitle: 'Manage wallet balances',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletsScreen())),
          ),
          _MoreTile(
            icon: Icons.settings_rounded,
            color: const Color(0xFF7C6AF7),
            title: 'Settings',
            subtitle: 'Budget, SMS import, preferences',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;
  const _MoreTile({required this.icon, required this.color, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF13131F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E1E30)),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                Text(subtitle, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF6B6B88)),
        ],
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index, current;
  final Function(int) onTap;
  const _NavItem({required this.icon, required this.label, required this.index, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = index == current;
    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? const Color(0xFF7C6AF7) : const Color(0xFF6B6B88), size: 24),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(
              fontSize: 10,
              color: active ? const Color(0xFF7C6AF7) : const Color(0xFF6B6B88),
              fontWeight: active ? FontWeight.w600 : FontWeight.normal,
            )),
          ],
        ),
      ),
    );
  }
}

// ── Income Screen ─────────────────────────────────────────────────────────────
class IncomeScreen extends StatelessWidget {
  const IncomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Income')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddIncome(context),
        backgroundColor: const Color(0xFF2ED573),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: state.income.isEmpty
          ? const Center(child: Text('No income added yet.\nTap + to add.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B6B88))))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.income.length,
              itemBuilder: (_, i) {
                final inc = state.income[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF13131F),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF1E1E30)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: const Color(0xFF0D1F0D), borderRadius: BorderRadius.circular(10)),
                        child: const Center(child: Text('💰', style: TextStyle(fontSize: 18))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(inc.source, style: const TextStyle(fontWeight: FontWeight.w500)),
                            Text('${inc.wallet} · ${inc.date}', style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(fmt.format(inc.amount), style: const TextStyle(color: Color(0xFF2ED573), fontWeight: FontWeight.w700)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Color(0xFF6B6B88), size: 18),
                        onPressed: () => state.deleteIncome(inc.id!, inc.wallet, inc.amount),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showAddIncome(BuildContext context) {
    final sourceCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String wallet = 'Bank';
    String date = DateTime.now().toIso8601String().substring(0, 10);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Container(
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
              const Text('Add Income', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              _buildField('Source (e.g. Salary, Freelance)', sourceCtrl),
              const SizedBox(height: 12),
              _buildField('Amount (₹)', amountCtrl, keyboard: TextInputType.number),
              const SizedBox(height: 12),
              // Wallet dropdown
              Consumer<AppState>(builder: (_, state, __) {
                final wallets = state.wallets.map((w) => w.name).toList();
                if (!wallets.contains(wallet)) wallet = wallets.isNotEmpty ? wallets.first : 'Bank';
                return _buildDropdown(wallet, wallets, (v) => setS(() => wallet = v!));
              }),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final source = sourceCtrl.text.trim();
                    final amount = double.tryParse(amountCtrl.text.trim());
                    if (source.isEmpty || amount == null || amount <= 0) return;
                    await ctx.read<AppState>().addIncome(Income(source: source, amount: amount, category: 'Other', wallet: wallet, date: date));
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2ED573),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Save Income', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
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
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2ED573))),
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

// ── Wallets Screen ────────────────────────────────────────────────────────────
class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Wallets')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF13131F),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF1E1E30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total Balance', style: TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
                const SizedBox(height: 4),
                Text(fmt.format(state.totalBalance),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ...state.wallets.map((w) => _WalletEditCard(wallet: w, state: state, fmt: fmt)),
        ],
      ),
    );
  }
}

class _WalletEditCard extends StatefulWidget {
  final dynamic wallet;
  final AppState state;
  final NumberFormat fmt;
  const _WalletEditCard({required this.wallet, required this.state, required this.fmt});

  @override
  State<_WalletEditCard> createState() => _WalletEditCardState();
}

class _WalletEditCardState extends State<_WalletEditCard> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.wallet.balance.toStringAsFixed(0));
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF1E1E30)),
    ),
    child: Row(
      children: [
        Text(widget.wallet.icon, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.wallet.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              Row(
                children: [
                  const Text('₹ ', style: TextStyle(color: Color(0xFF6B6B88))),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Color(0xFF7C6AF7), fontWeight: FontWeight.w700, fontSize: 16),
                      decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ElevatedButton(
          onPressed: () async {
            final balance = double.tryParse(_ctrl.text);
            if (balance != null) {
              await widget.state.updateWalletBalance(widget.wallet.name, balance);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('${widget.wallet.name} updated!'),
                  backgroundColor: const Color(0xFF2ED573),
                ));
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7C6AF7),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: const Text('Save', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}



