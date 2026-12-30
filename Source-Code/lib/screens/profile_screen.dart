import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editNameDialog(BuildContext context, AppState appState) async {
    final controller = TextEditingController(
      text: appState.currentUser?.displayName ?? '',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Display Name'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Display Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.length >= 2) {
      await appState.updateDisplayName(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.currentUser;
    final prefs = appState.preferences;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          InfoCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(Icons.person_outline, color: colorScheme.primary),
              ),
              title: Text(user?.displayName ?? 'Caregiver'),
              subtitle: Text(user?.email ?? 'Local Demo'),
              trailing: IconButton(
                tooltip: 'Edit name',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editNameDialog(context, appState),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Appearance'),
          const SizedBox(height: AppSpacing.xs),
          InfoCard(
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('System'),
                  icon: Icon(Icons.settings_brightness_outlined),
                ),
              ],
              selected: {prefs.themeMode},
              onSelectionChanged: (selected) {
                appState.setThemeMode(selected.first);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Notifications'),
          const SizedBox(height: AppSpacing.xs),
          InfoCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Respite Break Reminders'),
                  subtitle: const Text('Optional local reminders on Android'),
                  value: prefs.respiteRemindersEnabled,
                  onChanged: appState.setRespiteReminders,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Care Task Reminders'),
                  subtitle: const Text('Reminders when tasks are due'),
                  value: prefs.taskRemindersEnabled,
                  onChanged: appState.setTaskReminders,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Privacy & Data'),
          const SizedBox(height: AppSpacing.xs),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Local Demo Storage',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your respite breaks, tasks, self-check results, and preferences are stored locally on this device. No cloud backend is currently connected.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                if (appState.lastSelfCheck != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton.icon(
                    onPressed: () async {
                      final confirmed = await confirmActionDialog(
                        context,
                        title: 'Clear saved self-check?',
                        message: 'This will remove your last private wellbeing reflection from this device.',
                        confirmLabel: 'Clear',
                        isDestructive: true,
                      );
                      if (confirmed) await appState.clearSelfCheck();
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Clear Self-Check Data'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SecondaryButton(
            label: 'Sign Out',
            icon: Icons.logout_rounded,
            onPressed: () async {
              final confirmed = await confirmActionDialog(
                context,
                title: 'Sign out?',
                message: 'You can sign back in or continue as demo anytime.',
                confirmLabel: 'Sign Out',
              );
              if (confirmed) await appState.signOut();
            },
          ),
        ],
      ),
    );
  }
}
