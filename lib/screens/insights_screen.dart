import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/app_state.dart';
import '../models/expense.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    final breakdown = state.categoryBreakdown;
    final total = breakdown.values.fold(0.0, (s, v) => s + v);
    final sorted = breakdown.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // Daily spending data
    final dailyMap = <int, double>{};
    for (final e in state.expenses) {
      final day = int.tryParse(e.date.split('-').last) ?? 0;
      dailyMap[day] = (dailyMap[day] ?? 0) + e.amount;
    }
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final dailyBudget = state.budget > 0 ? state.budget / daysInMonth : 0.0;

    // Smart insights
    final insights = _buildInsights(state, dailyMap, dailyBudget, fmt);

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Smart insight cards
            if (insights.isNotEmpty) ...[
              const Text('Smart Analysis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              ...insights.map((i) => _InsightCard(insight: i)),
              const SizedBox(height: 24),
            ],

            // Daily spending chart
            const Text('Daily Spending', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _DailyChart(dailyMap: dailyMap, dailyBudget: dailyBudget, daysInMonth: daysInMonth, today: now.day),
            const SizedBox(height: 24),

            // Category breakdown
            const Text('By Category', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (sorted.isEmpty)
              const Center(child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('No data yet', style: TextStyle(color: Color(0xFF6B6B88))),
              ))
            else
              ...sorted.map((entry) {
                final pct = total > 0 ? entry.value / total : 0.0;
                return _CategoryBar(
                  category: entry.key,
                  amount: entry.value,
                  pct: pct,
                  fmt: fmt,
                );
              }),
          ],
        ),
      ),
    );
  }

  List<_Insight> _buildInsights(AppState state, Map<int, double> dailyMap, double dailyBudget, NumberFormat fmt) {
    final insights = <_Insight>[];
    final now = DateTime.now();

    // Biggest spending day
    if (dailyMap.isNotEmpty) {
      final biggest = dailyMap.entries.reduce((a, b) => a.value > b.value ? a : b);
      insights.add(_Insight(
        icon: '📅',
        color: const Color(0xFFFFC94A),
        title: 'Biggest spending day',
        body: 'Day ${biggest.key} — you spent ${fmt.format(biggest.value)}',
      ));
    }

    // Top category warning
    final breakdown = state.categoryBreakdown;
    if (breakdown.isNotEmpty) {
      final top = breakdown.entries.reduce((a, b) => a.value > b.value ? a : b);
      final topPct = state.monthSpent > 0 ? (top.value / state.monthSpent * 100).toStringAsFixed(0) : '0';
      insights.add(_Insight(
        icon: kCategoryIcons[top.key] ?? '💸',
        color: const Color(0xFF7C6AF7),
        title: '${top.key} is your top spend',
        body: '$topPct% of total — ${fmt.format(top.value)} this month',
      ));
    }

    // Projected overspend warning
    if (state.projectedSpend > state.budget && state.budget > 0) {
      final over = state.projectedSpend - state.budget;
      insights.add(_Insight(
        icon: '⚠️',
        color: const Color(0xFFFF4757),
        title: 'On track to overspend',
        body: 'At this rate, you\'ll exceed budget by ${fmt.format(over)}',
      ));
    } else if (state.budget > 0 && state.projectedSpend < state.budget * 0.8) {
      insights.add(_Insight(
        icon: '✅',
        color: const Color(0xFF2ED573),
        title: 'Good spending pace!',
        body: 'Projected to stay under budget by ${fmt.format(state.budget - state.projectedSpend)}',
      ));
    }

    // Daily average
    if (now.day > 1 && state.monthSpent > 0) {
      final avg = state.monthSpent / now.day;
      final cmp = dailyBudget > 0 ? avg / dailyBudget : 0.0;
      final cmpStr = cmp > 1 ? '${((cmp - 1) * 100).toStringAsFixed(0)}% above' : '${((1 - cmp) * 100).toStringAsFixed(0)}% below';
      insights.add(_Insight(
        icon: '📊',
        color: const Color(0xFF36D9C4),
        title: 'Daily average: ${fmt.format(avg)}',
        body: '$cmpStr your daily budget of ${fmt.format(dailyBudget)}',
      ));
    }

    return insights;
  }
}

class _Insight {
  final String icon, title, body;
  final Color color;
  _Insight({required this.icon, required this.title, required this.body, required this.color});
}

class _InsightCard extends StatelessWidget {
  final _Insight insight;
  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: insight.color.withOpacity(0.3)),
    ),
    child: Row(
      children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: insight.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(child: Text(insight.icon, style: const TextStyle(fontSize: 18))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(insight.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 2),
              Text(insight.body, style: const TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DailyChart extends StatelessWidget {
  final Map<int, double> dailyMap;
  final double dailyBudget;
  final int daysInMonth, today;
  const _DailyChart({required this.dailyMap, required this.dailyBudget, required this.daysInMonth, required this.today});

  @override
  Widget build(BuildContext context) {
    final maxY = [
      ...dailyMap.values,
      dailyBudget,
    ].fold(0.0, (a, b) => a > b ? a : b) * 1.2;

    final bars = List.generate(today, (i) {
      final day = i + 1;
      final amount = dailyMap[day] ?? 0.0;
      final isOver = dailyBudget > 0 && amount > dailyBudget;
      return BarChartGroupData(
        x: day,
        barRods: [
          BarChartRodData(
            toY: amount,
            color: isOver ? const Color(0xFFFF4757) : const Color(0xFF7C6AF7),
            width: daysInMonth > 20 ? 6 : 10,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });

    return Container(
      height: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF13131F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E1E30)),
      ),
      child: BarChart(
        BarChartData(
          maxY: maxY > 0 ? maxY : 1000,
          barGroups: bars,
          gridData: FlGridData(
            show: true,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => FlLine(color: const Color(0xFF1E1E30), strokeWidth: 1),
            drawVerticalLine: false,
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: daysInMonth > 20 ? 5 : 3,
                getTitlesWidget: (val, _) => Text(
                  '${val.toInt()}',
                  style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 9),
                ),
              ),
            ),
          ),
          extraLinesData: dailyBudget > 0
              ? ExtraLinesData(horizontalLines: [
                  HorizontalLine(
                    y: dailyBudget,
                    color: const Color(0xFFFFC94A).withOpacity(0.6),
                    strokeWidth: 1.5,
                    dashArray: [4, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      style: const TextStyle(color: Color(0xFFFFC94A), fontSize: 9),
                      labelResolver: (_) => 'limit',
                    ),
                  ),
                ])
              : null,
        ),
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final String category;
  final double amount, pct;
  final NumberFormat fmt;
  const _CategoryBar({required this.category, required this.amount, required this.pct, required this.fmt});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF1E1E30)),
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${kCategoryIcons[category] ?? '💸'} $category',
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(fmt.format(amount),
                    style: const TextStyle(color: Color(0xFFFF6B6B), fontWeight: FontWeight.w700, fontSize: 13)),
                Text('${(pct * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct,
            backgroundColor: const Color(0xFF1E1E30),
            valueColor: AlwaysStoppedAnimation(
              pct > 0.4 ? const Color(0xFFFF6B6B) : const Color(0xFF7C6AF7),
            ),
            minHeight: 6,
          ),
        ),
      ],
    ),
  );
}

const kCategoryIcons = {
  'Food': '🍛', 'Transport': '🚗', 'Shopping': '🛍️',
  'Entertainment': '🎬', 'Health': '💊', 'Utilities': '💡',
  'Rent': '🏠', 'Subscriptions': '📱', 'Other': '💸',
};
