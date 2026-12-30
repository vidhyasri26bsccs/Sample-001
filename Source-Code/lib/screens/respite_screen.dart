import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class RespiteScreen extends StatelessWidget {
  const RespiteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final upcoming = appState.upcomingRespite;
    final completed = appState.respiteEntries.where((e) => e.status == RespiteStatus.completed || (e.isPast && e.status != RespiteStatus.cancelled)).toList()
      ..sort((a, b) => b.startDateTime.compareTo(a.startDateTime));
    final cancelled = appState.respiteEntries.where((e) => e.status == RespiteStatus.cancelled).toList()
      ..sort((a, b) => b.startDateTime.compareTo(a.startDateTime));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Respite Breaks'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Upcoming'), Tab(text: 'Completed'), Tab(text: 'Cancelled')],
          ),
        ),
        body: TabBarView(
          children: [
            _RespiteList(entries: upcoming, emptyTitle: 'No upcoming breaks', emptyMessage: 'Schedule even a short break to rest and recharge. You deserve support too.', onAdd: () => _openRespiteSheet(context)),
            _RespiteList(entries: completed, emptyTitle: 'No completed breaks yet', emptyMessage: 'Breaks you finish will appear here.'),
            _RespiteList(entries: cancelled, emptyTitle: 'No cancelled breaks', emptyMessage: 'Cancelled respite sessions will appear here.'),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openRespiteSheet(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Break'),
        ),
      ),
    );
  }

  void _openRespiteSheet(BuildContext context, {RespiteEntry? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _RespiteFormSheet(existing: existing),
    );
  }
}

class _RespiteList extends StatelessWidget {
  final List<RespiteEntry> entries;
  final String emptyTitle;
  final String emptyMessage;
  final VoidCallback? onAdd;

  const _RespiteList({required this.entries, required this.emptyTitle, required this.emptyMessage, this.onAdd});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return EmptyStateView(
        icon: Icons.event_available_outlined,
        title: emptyTitle,
        message: emptyMessage,
        actionLabel: onAdd != null ? 'Schedule Break' : null,
        onAction: onAdd,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 96),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) => _RespiteCard(entry: entries[index]),
    );
  }
}

class _RespiteCard extends StatelessWidget {
  final RespiteEntry entry;
  const _RespiteCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final colorScheme = Theme.of(context).colorScheme;
    final dateText = DateFormat('EEE, MMM d, y').format(entry.date);
    final timeText = '${entry.startTime.format(context)} - ${entry.endTime.format(context)}';
    final statusLabel = switch (entry.status) {
      RespiteStatus.upcoming => entry.isPast ? 'Past' : 'Upcoming',
      RespiteStatus.completed => 'Completed',
      RespiteStatus.cancelled => 'Cancelled',
    };

    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(Icons.spa_outlined, color: colorScheme.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.activity, style: Theme.of(context).textTheme.titleMedium),
                    Text('$dateText • $timeText'),
                    const SizedBox(height: 2),
                    Text(statusLabel, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'edit') {
                    showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _RespiteFormSheet(existing: entry));
                  } else if (value == 'complete') {
                    await appState.addOrUpdateRespite(entry.copyWith(status: RespiteStatus.completed));
                  } else if (value == 'cancel') {
                    await appState.addOrUpdateRespite(entry.copyWith(status: RespiteStatus.cancelled));
                  } else if (value == 'delete') {
                    final confirmed = await confirmActionDialog(context, title: 'Delete respite break?', message: 'Are you sure you want to remove "${entry.activity}"?', confirmLabel: 'Delete', isDestructive: true);
                    if (confirmed) await appState.deleteRespite(entry.id);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  if (entry.status != RespiteStatus.completed) const PopupMenuItem(value: 'complete', child: Text('Mark completed')),
                  if (entry.status != RespiteStatus.cancelled) const PopupMenuItem(value: 'cancel', child: Text('Cancel break')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          if (entry.notes.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(entry.notes, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
          ],
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(entry.reminderEnabled ? Icons.notifications_active_outlined : Icons.notifications_off_outlined, size: 16, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                entry.reminderEnabled ? 'Reminder ${entry.reminderMinutesBefore} min before' : 'Reminder off',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RespiteFormSheet extends StatefulWidget {
  final RespiteEntry? existing;
  const _RespiteFormSheet({this.existing});

  @override
  State<_RespiteFormSheet> createState() => _RespiteFormSheetState();
}

class _RespiteFormSheetState extends State<_RespiteFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _notesCtrl;
  late DateTime _date;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late String _breakType;
  late bool _reminderEnabled;
  late int _reminderMinutes;
  String? _timeError;
  bool _saving = false;

  static const _breakTypes = [
    'Personal Break',
    'Short Walk',
    'Nap / Rest',
    'Coffee with a Friend',
    'Medical Appointment (self)',
    'Hobby Time',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _date = e?.date ?? DateTime.now().add(const Duration(days: 1));
    _startTime = e?.startTime ?? const TimeOfDay(hour: 14, minute: 0);
    _endTime = e?.endTime ?? const TimeOfDay(hour: 15, minute: 0);
    _breakType = _breakTypes.contains(e?.activity) ? e!.activity : (e?.activity ?? _breakTypes.first);
    _reminderEnabled = e?.reminderEnabled ?? true;
    _reminderMinutes = e?.reminderMinutesBefore ?? 30;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(context: context, initialTime: isStart ? _startTime : _endTime);
    if (picked != null) {
      setState(() {
        if (isStart) { _startTime = picked; } else { _endTime = picked; }
        _timeError = null;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!RespiteEntry.isEndAfterStart(_startTime, _endTime)) {
      setState(() => _timeError = 'End time must be after start time.');
      return;
    }
    setState(() => _saving = true);
    final entry = RespiteEntry(
      id: widget.existing?.id ?? 'rsp_${DateTime.now().microsecondsSinceEpoch}',
      date: _date,
      startHour: _startTime.hour,
      startMinute: _startTime.minute,
      endHour: _endTime.hour,
      endMinute: _endTime.minute,
      activity: _breakType,
      notes: _notesCtrl.text.trim(),
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      status: widget.existing?.status ?? RespiteStatus.upcoming,
      reminderEnabled: _reminderEnabled,
      reminderMinutesBefore: _reminderMinutes,
    );
    await context.read<AppState>().addOrUpdateRespite(entry);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.existing == null ? 'Schedule Respite Break' : 'Edit Respite Break', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _breakTypes.contains(_breakType) ? _breakType : _breakTypes.first,
                decoration: const InputDecoration(labelText: 'Break type'),
                items: _breakTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) { if (v != null) setState(() => _breakType = v); },
              ),
              const SizedBox(height: AppSpacing.md),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Date'),
                subtitle: Text(DateFormat('EEE, MMM d, y').format(_date)),
                onTap: _pickDate,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => _pickTime(isStart: true), icon: const Icon(Icons.schedule_outlined), label: Text('Start ${_startTime.format(context)}'))),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: OutlinedButton.icon(onPressed: () => _pickTime(isStart: false), icon: const Icon(Icons.schedule_outlined), label: Text('End ${_endTime.format(context)}'))),
                ],
              ),
              if (_timeError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(_timeError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: AppSpacing.md),
              AppTextField(controller: _notesCtrl, label: 'Notes (optional)', maxLines: 3, hint: 'Who will cover care, or anything to remember'),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Reminder for this break'),
                subtitle: const Text('Get a local reminder before your break starts'),
                value: _reminderEnabled,
                onChanged: (v) => setState(() => _reminderEnabled = v),
              ),
              if (_reminderEnabled)
                DropdownButtonFormField<int>(
                  initialValue: _reminderMinutes,
                  decoration: const InputDecoration(labelText: 'Remind me before'),
                  items: const [
                    DropdownMenuItem(value: 10, child: Text('10 minutes')),
                    DropdownMenuItem(value: 30, child: Text('30 minutes')),
                    DropdownMenuItem(value: 60, child: Text('1 hour')),
                    DropdownMenuItem(value: 120, child: Text('2 hours')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => _reminderMinutes = v); },
                ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(label: 'Save Break', onPressed: _save, isLoading: _saving),
            ],
          ),
        ),
      ),
    );
  }
}
