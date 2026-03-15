import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_state.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final challenges = _buildChallenges(state, fmt);
    final streaks = _buildStreaks(state);

    return Scaffold(
      appBar: AppBar(title: const Text('Challenges')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Habit score banner
            _HabitBanner(score: state.habitScore),
            const SizedBox(height: 24),

            // Streaks
            const Text('Streaks 🔥', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...streaks.map((s) => _StreakCard(streak: s)),
            const SizedBox(height: 24),

            // Challenges
            const Text('Challenges', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...challenges.map((c) => _ChallengeCard(challenge: c)),
          ],
        ),
      ),
    );
  }

  List<_Challenge> _buildChallenges(AppState state, NumberFormat fmt) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysPassed = now.day;
    final pct = state.budget > 0 ? state.monthSpent / state.budget : 0.0;
    final breakdown = state.categoryBreakdown;

    return [
      _Challenge(
        title: 'Stay Under Budget',
        description: 'Spend less than ${fmt.format(state.budget)} this month',
        icon: '🎯',
        progress: pct.clamp(0.0, 1.0),
        progressLabel: '${fmt.format(state.monthSpent)} of ${fmt.format(state.budget)}',
        completed: pct < 1.0 && daysPassed == daysInMonth,
        failed: pct >= 1.0,
        color: pct >= 1.0 ? const Color(0xFFFF4757) : pct >= 0.85 ? const Color(0xFFFFC94A) : const Color(0xFF2ED573),
      ),
      _Challenge(
        title: 'No Swiggy Week',
        description: 'Keep Food spending under ₹500 this week',
        icon: '🥗',
        progress: ((breakdown['Food'] ?? 0) / 500).clamp(0.0, 1.0),
        progressLabel: '${fmt.format(breakdown['Food'] ?? 0)} of ₹500',
        completed: (breakdown['Food'] ?? 0) < 500,
        failed: (breakdown['Food'] ?? 0) >= 500,
        color: (breakdown['Food'] ?? 0) >= 500 ? const Color(0xFFFF4757) : const Color(0xFF2ED573),
      ),
      _Challenge(
        title: 'Save 20%',
        description: 'Keep spending under 80% of your budget',
        icon: '💰',
        progress: pct.clamp(0.0, 1.0),
        progressLabel: '${(pct * 100).toStringAsFixed(0)}% used',
        completed: pct <= 0.8 && daysPassed == daysInMonth,
        failed: pct > 0.8,
        color: pct > 0.8 ? const Color(0xFFFF4757) : const Color(0xFF7C6AF7),
      ),
      _Challenge(
        title: 'Entertainment Cap',
        description: 'Keep entertainment under ₹1,000 this month',
        icon: '🎬',
        progress: ((breakdown['Entertainment'] ?? 0) / 1000).clamp(0.0, 1.0),
        progressLabel: '${fmt.format(breakdown['Entertainment'] ?? 0)} of ₹1,000',
        completed: (breakdown['Entertainment'] ?? 0) < 1000 && daysPassed == daysInMonth,
        failed: (breakdown['Entertainment'] ?? 0) >= 1000,
        color: (breakdown['Entertainment'] ?? 0) >= 1000 ? const Color(0xFFFF4757) : const Color(0xFF36D9C4),
      ),
    ];
  }

  List<_Streak> _buildStreaks(AppState state) {
    final expenses = state.expenses;
    final now = DateTime.now();

    // Days logged streak — consecutive days with at least one expense
    int logStreak = 0;
    for (int i = 0; i < 30; i++) {
      final day = now.subtract(Duration(days: i)).toIso8601String().substring(0, 10);
      if (expenses.any((e) => e.date == day)) {
        logStreak++;
      } else {
        break;
      }
    }

    // Under budget streak — consecutive days under daily budget
    final dailyBudget = state.budget > 0 ? state.budget / DateTime(now.year, now.month + 1, 0).day : 0.0;
    int underStreak = 0;
    if (dailyBudget > 0) {
      for (int i = 0; i < 30; i++) {
        final day = now.subtract(Duration(days: i)).toIso8601String().substring(0, 10);
        final dayTotal = expenses.where((e) => e.date == day).fold(0.0, (s, e) => s + e.amount);
        if (dayTotal <= dailyBudget) {
          underStreak++;
        } else {
          break;
        }
      }
    }

    return [
      _Streak(
        title: 'Logging Streak',
        description: 'Consecutive days you tracked expenses',
        icon: '📝',
        days: logStreak,
        color: const Color(0xFF7C6AF7),
      ),
      _Streak(
        title: 'Under Budget Streak',
        description: 'Consecutive days under daily limit',
        icon: '✅',
        days: underStreak,
        color: const Color(0xFF2ED573),
      ),
    ];
  }
}

class _Challenge {
  final String title, description, icon, progressLabel;
  final double progress;
  final bool completed, failed;
  final Color color;
  _Challenge({required this.title, required this.description, required this.icon,
    required this.progress, required this.progressLabel, required this.completed,
    required this.failed, required this.color});
}

class _Streak {
  final String title, description, icon;
  final int days;
  final Color color;
  _Streak({required this.title, required this.description, required this.icon,
    required this.days, required this.color});
}

class _HabitBanner extends StatelessWidget {
  final int score;
  const _HabitBanner({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 80 ? const Color(0xFF2ED573) : score >= 50 ? const Color(0xFFFFC94A) : const Color(0xFFFF4757);
    final label = score >= 80 ? 'Excellent 🔥' : score >= 50 ? 'Decent 😐' : 'Needs work 😬';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.15), const Color(0xFF13131F)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 3)),
            child: Center(child: Text('$score', style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800))),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Habit Score', style: TextStyle(color: Color(0xFF9999AA), fontSize: 12)),
                Text(label, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  score >= 80 ? 'You\'re crushing it this month!' : score >= 50 ? 'Room for improvement.' : 'Time to cut back.',
                  style: const TextStyle(color: Color(0xFF9999AA), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  final _Streak streak;
  const _StreakCard({required this.streak});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF1E1E30)),
    ),
    child: Row(
      children: [
        Text(streak.icon, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(streak.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              Text(streak.description, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
            ],
          ),
        ),
        Column(
          children: [
            Text('${streak.days}', style: TextStyle(color: streak.color, fontSize: 28, fontWeight: FontWeight.w800)),
            Text('days', style: TextStyle(color: streak.color.withOpacity(0.7), fontSize: 11)),
          ],
        ),
      ],
    ),
  );
}

class _ChallengeCard extends StatelessWidget {
  final _Challenge challenge;
  const _ChallengeCard({required this.challenge});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF13131F),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: challenge.failed ? const Color(0xFFFF4757).withOpacity(0.4)
            : challenge.completed ? const Color(0xFF2ED573).withOpacity(0.4)
            : const Color(0xFF1E1E30),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(challenge.icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(challenge.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  Text(challenge.description, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 12)),
                ],
              ),
            ),
            if (challenge.completed) const Text('✅', style: TextStyle(fontSize: 18)),
            if (challenge.failed) const Text('❌', style: TextStyle(fontSize: 18)),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: challenge.progress,
            backgroundColor: const Color(0xFF1E1E30),
            valueColor: AlwaysStoppedAnimation(challenge.color),
            minHeight: 7,
          ),
        ),
        const SizedBox(height: 4),
        Text(challenge.progressLabel, style: const TextStyle(color: Color(0xFF6B6B88), fontSize: 11)),
      ],
    ),
  );
}
