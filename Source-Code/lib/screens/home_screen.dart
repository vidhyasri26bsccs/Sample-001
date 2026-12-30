import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'relaxation_screen.dart';
import 'self_check_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final userName = appState.currentUser?.displayName ?? 'Caregiver';
    final nextBreak = appState.upcomingRespite.isNotEmpty ? appState.upcomingRespite.first : null;
    final today = DateTime.now();
    final todaysTasks = appState.tasks.where((t) {
      final d = t.dueDateTime;
      return !t.isCompleted && d.year == today.year && d.month == today.month && d.day == today.day;
    }).toList()
      ..sort((a, b) => a.dueDateTime.compareTo(b.dueDateTime));
    final upcomingTasks = appState.upcomingTasks.take(3).toList();
    final lastCheck = appState.lastSelfCheck;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CaregiverCare'),
        actions: [
          IconButton(
            tooltip: 'Wellbeing Self-Check',
            icon: const Icon(Icons.favorite_outline_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelfCheckScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text('${_greeting()}, $userName', style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'You are doing meaningful work. Remember to pause and breathe today.',
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoCard(
            color: colorScheme.primaryContainer.withValues(alpha: 0.55),
            child: Row(
              children: [
                Icon(Icons.spa_rounded, size: 32, color: colorScheme.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Daily Encouragement', style: textTheme.labelLarge?.copyWith(color: colorScheme.primary)),
                      const SizedBox(height: 4),
                      const Text('Small moments of rest help you care with patience and strength.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Quick Actions'),
          const SizedBox(height: AppSpacing.sm),
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 560 ? 3 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.35,
            children: [
              _QuickActionTile(
                icon: Icons.event_available_rounded,
                label: 'Respite Breaks',
                subtitle: nextBreak == null ? 'Plan a break' : DateFormat('MMM d').format(nextBreak.date),
                onTap: () => appState.setTabIndex(1),
              ),
              _QuickActionTile(
                icon: Icons.checklist_rounded,
                label: 'Care Tasks',
                subtitle: '${appState.upcomingTasks.length} upcoming',
                onTap: () => appState.setTabIndex(2),
              ),
              _QuickActionTile(
                icon: Icons.self_improvement_rounded,
                label: 'Relaxation',
                subtitle: 'Breathing & calm',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RelaxationScreen())),
              ),
              _QuickActionTile(
                icon: Icons.monitor_heart_outlined,
                label: 'Self-Check',
                subtitle: lastCheck == null ? 'Private check-in' : lastCheck.category,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelfCheckScreen())),
              ),
              _QuickActionTile(
                icon: Icons.forum_outlined,
                label: 'Community',
                subtitle: 'Peer support',
                onTap: () => appState.setTabIndex(3),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(title: "Today's Caregiving Activities", actionLabel: 'See all', onAction: () => appState.setTabIndex(2)),
          const SizedBox(height: AppSpacing.xs),
          if (todaysTasks.isEmpty && upcomingTasks.isEmpty)
            InfoCard(
              onTap: () => appState.setTabIndex(2),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('No activities scheduled for today. Tap to plan and share tasks.')),
                ],
              ),
            )
          else
            ...((todaysTasks.isNotEmpty ? todaysTasks : upcomingTasks).take(3).map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InfoCard(
                    onTap: () => appState.setTabIndex(2),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: colorScheme.secondaryContainer,
                        child: Icon(Icons.task_alt_rounded, color: colorScheme.onSecondaryContainer),
                      ),
                      title: Text(t.title),
                      subtitle: Text('${DateFormat('h:mm a').format(t.dueDateTime)} • ${t.assignee} • ${_statusLabel(t.status)}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
                ))),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(title: 'Next Respite Break', actionLabel: 'See all', onAction: () => appState.setTabIndex(1)),
          const SizedBox(height: AppSpacing.xs),
          if (nextBreak == null)
            InfoCard(
              onTap: () => appState.setTabIndex(1),
              child: const Row(
                children: [
                  Icon(Icons.calendar_today_outlined),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('No upcoming breaks scheduled yet. Tap to plan some time for yourself.')),
                ],
              ),
            )
          else
            InfoCard(
              onTap: () => appState.setTabIndex(1),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  child: Icon(Icons.spa_outlined, color: colorScheme.primary),
                ),
                title: Text(nextBreak.activity),
                subtitle: Text(
                  '${DateFormat('EEE, MMM d').format(nextBreak.date)} • ${nextBreak.startTime.format(context)} - ${nextBreak.endTime.format(context)}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(title: 'Wellbeing Summary', actionLabel: 'Open', onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelfCheckScreen()))),
          const SizedBox(height: AppSpacing.xs),
          InfoCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelfCheckScreen())),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(Icons.monitor_heart_outlined, color: colorScheme.primary),
              ),
              title: Text(lastCheck == null ? 'No self-check yet' : lastCheck.category),
              subtitle: Text(lastCheck == null
                  ? 'Take a gentle, non-diagnostic self-check when you are ready.'
                  : 'Last check: ${DateFormat('MMM d, y').format(lastCheck.completedAt)}'),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
        ],
      ),
    );
  }

  static String _statusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return 'Pending';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.completed:
        return 'Completed';
    }
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionTile({required this.icon, required this.label, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InfoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: colorScheme.primary, size: 26),
          const SizedBox(height: AppSpacing.sm),
          Text(label, style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(subtitle, style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
