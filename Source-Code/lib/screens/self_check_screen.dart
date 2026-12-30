import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SelfCheckScreen extends StatefulWidget {
  const SelfCheckScreen({super.key});

  @override
  State<SelfCheckScreen> createState() => _SelfCheckScreenState();
}

class _SelfCheckScreenState extends State<SelfCheckScreen> {
  int _step = 0;
  final List<int?> _answers = [null, null, null];
  bool _showResult = false;
  bool _showHistory = false;

  static const _questions = [
    _Question(
      title: 'How stressed have you felt lately?',
      subtitle: 'Think about the past few days.',
      options: ['Very calm', 'Mostly calm', 'Somewhat stressed', 'Very stressed', 'Overwhelmed'],
    ),
    _Question(
      title: 'How well are you resting?',
      subtitle: 'Including sleep and small breaks.',
      options: ['Very poorly', 'Not well', 'Okay', 'Fairly well', 'Very well'],
    ),
    _Question(
      title: 'How supported do you feel?',
      subtitle: 'From family, friends, or your community.',
      options: ['Not supported', 'A little supported', 'Somewhat supported', 'Well supported', 'Very supported'],
    ),
  ];

  // Map option index (0..4) to score 1..5. For stress, higher index = higher stress.
  // For rest/support, higher index = better (higher score).
  int _scoreFor(int questionIndex, int optionIndex) {
    final v = optionIndex + 1; // 1..5
    if (questionIndex == 0) return v; // stress: 1 calm .. 5 overwhelmed
    return v; // rest/support: 1 poor .. 5 good
  }

  Future<void> _submit() async {
    if (_answers.any((a) => a == null)) return;
    final result = SelfCheckResult(
      stressLevel: _scoreFor(0, _answers[0]!),
      restLevel: _scoreFor(1, _answers[1]!),
      supportLevel: _scoreFor(2, _answers[2]!),
      completedAt: DateTime.now(),
    );
    await context.read<AppState>().saveSelfCheck(result);
    if (mounted) setState(() => _showResult = true);
  }

  void _reset() {
    setState(() {
      _step = 0;
      _answers.setAll(0, [null, null, null]);
      _showResult = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final last = appState.lastSelfCheck;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wellbeing Self-Check'),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: Icon(_showHistory ? Icons.edit_note_rounded : Icons.history_rounded),
            onPressed: () => setState(() => _showHistory = !_showHistory),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          InfoCard(
            color: colorScheme.primaryContainer.withValues(alpha: 0.4),
            child: const Text(
              'This short, private check-in is for gentle self-reflection only. It is not a medical diagnosis or a professional assessment. Your answers are saved locally on this device.',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_showHistory) ...[
            _HistoryView(history: appState.selfCheckHistory),
            const SizedBox(height: AppSpacing.md),
            if (appState.selfCheckHistory.isNotEmpty)
              SecondaryButton(
                label: 'Clear History',
                icon: Icons.delete_outline_rounded,
                onPressed: () async {
                  final ok = await confirmActionDialog(
                    context,
                    title: 'Clear self-check history?',
                    message: 'Remove your saved self-check results from this device?',
                    confirmLabel: 'Clear',
                    isDestructive: true,
                  );
                  if (ok) {
                    await appState.clearSelfCheck();
                    if (mounted) setState(() { _showResult = false; _showHistory = false; });
                  }
                },
              ),
          ] else if (_showResult && last != null) ...[
            _ResultCard(result: last),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(label: 'Repeat Self-Check', onPressed: _reset),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'View History',
              icon: Icons.history_rounded,
              onPressed: () => setState(() => _showHistory = true),
            ),
          ] else ...[
            _ProgressHeader(step: _step, total: _questions.length),
            const SizedBox(height: AppSpacing.md),
            _QuestionCard(
              question: _questions[_step],
              selectedIndex: _answers[_step],
              onSelected: (i) => setState(() => _answers[_step] = i),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: SecondaryButton(
                      label: 'Back',
                      onPressed: () => setState(() => _step--),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryButton(
                    label: _step == _questions.length - 1 ? 'See My Results' : 'Next',
                    onPressed: _answers[_step] == null
                        ? null
                        : () {
                            if (_step < _questions.length - 1) {
                              setState(() => _step++);
                            } else {
                              _submit();
                            }
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Exit'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Question {
  final String title;
  final String subtitle;
  final List<String> options;
  const _Question({required this.title, required this.subtitle, required this.options});
}

class _ProgressHeader extends StatelessWidget {
  final int step;
  final int total;
  const _ProgressHeader({required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    final value = (step + 1) / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Question ${step + 1} of $total', style: Theme.of(context).textTheme.titleSmall),
            Text('${(value * 100).round()}%', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: value, minHeight: 10),
        ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final _Question question;
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  const _QuestionCard({required this.question, required this.selectedIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(question.subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.md),
          ...List.generate(question.options.length, (i) {
            final selected = selectedIndex == i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onSelected(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant,
                      width: selected ? 2 : 1,
                    ),
                    color: selected ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.45) : null,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(question.options[i])),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final SelfCheckResult result;
  const _ResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (catColor, icon) = switch (result.category) {
      'High Support Needed' => (Colors.orange, Icons.favorite_rounded),
      'Steady but Stretched' => (colorScheme.primary, Icons.spa_rounded),
      _ => (Colors.green, Icons.wb_sunny_rounded),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoCard(
          color: catColor.withValues(alpha: 0.08),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: catColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(result.category, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: catColor, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(result.summaryTitle, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(result.summaryBody),
              const SizedBox(height: AppSpacing.md),
              Text('Completed: ${DateFormat('MMM d, y • h:mm a').format(result.completedAt)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const SectionHeader(title: 'Supportive Suggestions'),
        const SizedBox(height: AppSpacing.xs),
        ...result.suggestions.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InfoCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline_rounded, size: 20, color: colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Note: This self-check is non-diagnostic and does not replace professional advice. If you feel unsafe or in crisis, contact local emergency or health services.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _HistoryView extends StatelessWidget {
  final List<SelfCheckResult> history;
  const _HistoryView({required this.history});

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return const EmptyStateView(
        icon: Icons.history_rounded,
        title: 'No self-check history yet',
        message: 'Complete a self-check to see your reflections over time.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Your Wellbeing History'),
        const SizedBox(height: 4),
        Text(
          'A simple view of your past check-ins (for personal reflection only, not a medical record).',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.sm),
        // Simple progress visual: last 5 scores
        _TrendBar(history: history.take(5).toList().reversed.toList()),
        const SizedBox(height: AppSpacing.md),
        ...history.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: InfoCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _ScoreBadge(result: r),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.category, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(DateFormat('EEE, MMM d, y • h:mm a').format(r.completedAt),
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}

class _TrendBar extends StatelessWidget {
  final List<SelfCheckResult> history;
  const _TrendBar({required this.history});

  @override
  Widget build(BuildContext context) {
    if (history.length < 2) return const SizedBox.shrink();
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent check-ins', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: history.map((r) {
              // lower loadScore is "better" - show as support level visually
              final height = (24 + (18 - r.loadScore).clamp(0, 15) * 4).toDouble();
              final color = r.category == 'High Support Needed'
                  ? Colors.orange
                  : r.category == 'Steady but Stretched'
                      ? Theme.of(context).colorScheme.primary
                      : Colors.green;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Container(
                        height: height,
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(6)),
                      ),
                      const SizedBox(height: 4),
                      Text(DateFormat('MM/dd').format(r.completedAt), style: const TextStyle(fontSize: 10)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text('Taller bars indicate a lighter reported load at that time.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final SelfCheckResult result;
  const _ScoreBadge({required this.result});

  @override
  Widget build(BuildContext context) {
    final color = result.category == 'High Support Needed'
        ? Colors.orange
        : result.category == 'Steady but Stretched'
            ? Theme.of(context).colorScheme.primary
            : Colors.green;
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.15),
      child: Icon(Icons.favorite_rounded, color: color, size: 20),
    );
  }
}
