import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';
import '../models/expense.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      body: SafeArea(
        child: state.loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C6AF7)))
            : RefreshIndicator(
                color: const Color(0xFF7C6AF7),
                onRefresh: state.refresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('BrokeNoMore',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    foreground: Paint()
                                      ..shader = const LinearGradient(
                                        colors: [Color(0xFF7C6AF7), Color(0xFF36D9C4)],
                                      ).createShader(const Rect.fromLTWH(0, 0, 200, 30)),
                                  )),
                              Text(DateFormat('MMMM yyyy').format(DateTime.now()),
                                  style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 13)),
                            ],
                          ),
                          IconButton(
                            onPressed: state.refresh,
                            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF6B6B88)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Balance card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1A1040), Color(0xFF0D0D1F)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF2A2040)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Balance', style: TextStyle(color: Color(0xFF9999AA), fontSize: 13)),
                            const SizedBox(height: 8),
                            Text(fmt.format(state.totalBalance),
                                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white)),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _MiniStat(label: 'Spent', value: fmt.format(state.monthSpent), color: const Color(0xFFFF6B6B)),
                                const SizedBox(width: 24),
                                _MiniStat(label: 'Income', value: fmt.format(state.monthIncome), color: const Color(0xFF2ED573)),
                                const SizedBox(width: 24),
                                _MiniStat(label: 'Left', value: fmt.format(state.remaining), color: const Color(0xFF7C6AF7)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Stats row
                      Row(
                        children: [
                          Expanded(child: _StatCard(
                            label: 'Daily Budget',
                            value: fmt.format(state.dailyAllowed),
                            sub: '${state.daysLeftInMonth} days left',
                            color: const Color(0xFF7C6AF7),
                          )),
                          const SizedBox(width: 12),
                          Expanded(child: _StatCard(
                            label: 'Projected',
                            value: fmt.format(state.projectedSpend),
                            sub: 'end of month',
                            color: state.projectedSpend > state.budget
                                ? const Color(0xFFFF4757)
                                : const Color(0xFFFFC94A),
                          )),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Budget progress
                      _BudgetCard(state: state, fmt: fmt),
                      const SizedBox(height: 16),

                      // Habit score
                      _HabitScoreCard(score: state.habitScore),
                      const SizedBox(height: 20),

                      // Recent expenses
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Recent Expenses',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          TextButton(
                            onPressed: () {},
                            child: const Text('See all', style: TextStyle(color: Color(0xFF7C6AF7), fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (state.expenses.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFF13131F),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF1E1E30)),
                          ),
                          child: const Center(
                            child: Text('No expenses yet. Add your first one! →',
                                style: TextStyle(color: Color(0xFF6B6B88), fontSize: 13)),
                          ),
                        )
                      else
                        ...state.expenses.take(5).map((e) => _ExpenseRow(expense: e, fmt: fmt)),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _MiniStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
          Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      );
}

class _StatCard extends StatelessWidget {
  final String label, value, sub;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.sub, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF13131F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1E1E30)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
          ],
        ),
      );
}

class _BudgetCard extends StatelessWidget {
  final AppState state;
  final NumberFormat fmt;
  const _BudgetCard({required this.state, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final pct = state.budget > 0 ? (state.monthSpent / state.budget).clamp(0.0, 1.0) : 0.0;
    final color = pct > 0.9 ? const Color(0xFFFF4757) : pct > 0.75 ? const Color(0xFFFFC94A) : const Color(0xFF7C6AF7);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF13131F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E1E30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Monthly Budget', style: TextStyle(fontWeight: FontWeight.w600)),
              Text('${(pct * 100).toStringAsFixed(0)}%', style: TextStyle(color: color, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: const Color(0xFF1E1E30),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 6),
          Text('${fmt.format(state.monthSpent)} of ${fmt.format(state.budget)}',
              style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
        ],
      ),
    );
  }
}

class _HabitScoreCard extends StatelessWidget {
  final int score;
  const _HabitScoreCard({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 80 ? const Color(0xFF2ED573) : score >= 50 ? const Color(0xFFFFC94A) : const Color(0xFFFF4757);
    final emoji = score >= 80 ? '🔥' : score >= 50 ? '😐' : '😬';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF13131F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E1E30)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 3),
            ),
            child: Center(
              child: Text('$score', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Habit Score $emoji', style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  score >= 80 ? 'Great spending habits this month!' : score >= 50 ? 'Could be better. Watch the budget.' : 'Overspending detected. Slow down!',
                  style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final Expense expense;
  final NumberFormat fmt;
  const _ExpenseRow({required this.expense, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final icon = kCategoryIcons[expense.category] ?? '💸';
    return Container(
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(expense.description,
                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${expense.category} · ${expense.wallet} · ${expense.source == 'sms' ? '📲 SMS' : '✏️ Manual'}',
                    style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
              ],
            ),
          ),
          Text(fmt.format(expense.amount),
              style: const TextStyle(color: Color(0xFFFF6B6B), fontWeight: FontWeight.w700, fontSize: 14)),
        ],
      ),
    );
  }
}
