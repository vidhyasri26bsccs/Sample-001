import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class RelaxationScreen extends StatelessWidget {
  const RelaxationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const library = AppState.relaxationLibrary;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Relaxation Exercises')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          InfoCard(
            color: colorScheme.primaryContainer.withValues(alpha: 0.35),
            child: const Text('Short, gentle activities to help you pause. Go at a pace that feels comfortable.'),
          ),
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: 'Relaxation Library'),
          const SizedBox(height: AppSpacing.sm),
          ...library.map((exercise) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: InfoCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ExercisePlayerScreen(exercise: exercise)),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      child: Icon(exercise.icon, color: colorScheme.primary),
                    ),
                    title: Text(exercise.title),
                    subtitle: Text('${exercise.category} • ${exercise.durationLabel}\n${exercise.description}'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.play_arrow_rounded),
                  ),
                ),
              )),
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: 'Custom Relaxation Timer'),
          const SizedBox(height: AppSpacing.sm),
          const _CustomTimerCard(),
        ],
      ),
    );
  }
}

class ExercisePlayerScreen extends StatefulWidget {
  final RelaxationExercise exercise;
  const ExercisePlayerScreen({super.key, required this.exercise});

  @override
  State<ExercisePlayerScreen> createState() => _ExercisePlayerScreenState();
}

class _ExercisePlayerScreenState extends State<ExercisePlayerScreen> with SingleTickerProviderStateMixin {
  Timer? _timer;
  late int _remainingSeconds;
  bool _isRunning = false;
  late AnimationController _breathController;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.exercise.durationSeconds;
    _breathController = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breathController.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (_isRunning) {
      _pause();
      return;
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = widget.exercise.durationSeconds;
    }
    setState(() => _isRunning = true);
    if (widget.exercise.isBreathing) {
      _breathController.repeat(reverse: true);
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _breathController.stop();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    _breathController.stop();
    setState(() => _isRunning = false);
  }

  void _stop() {
    _timer?.cancel();
    _breathController.stop();
    _breathController.reset();
    setState(() {
      _isRunning = false;
      _remainingSeconds = widget.exercise.durationSeconds;
    });
  }

  String _formatTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _breathPhase() {
    // 16-second cycle: inhale 4, hold 4, exhale 4, rest 4
    final elapsed = widget.exercise.durationSeconds - _remainingSeconds;
    final phase = elapsed % 16;
    if (phase < 4) return 'Breathe in gently...';
    if (phase < 8) return 'Hold softly...';
    if (phase < 12) return 'Breathe out slowly...';
    return 'Rest...';
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.exercise.durationSeconds;
    final progress = total > 0 ? (total - _remainingSeconds) / total : 1.0;
    final stepIndex = ((progress * widget.exercise.steps.length).floor()).clamp(0, widget.exercise.steps.length - 1);
    final colorScheme = Theme.of(context).colorScheme;
    final isBreathing = widget.exercise.isBreathing;

    return Scaffold(
      appBar: AppBar(title: Text(widget.exercise.title)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            const Spacer(),
            if (isBreathing) ...[
              AnimatedBuilder(
                animation: _breathController,
                builder: (context, child) {
                  final scale = 0.75 + (_breathController.value * 0.35);
                  return Transform.scale(
                    scale: _isRunning ? scale : 0.85,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                        border: Border.all(color: colorScheme.primary, width: 4),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _formatTime(_remainingSeconds),
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _remainingSeconds == 0
                    ? 'Session complete. Well done.'
                    : (_isRunning ? _breathPhase() : 'Follow a comfortable natural breathing pace.'),
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ] else ...[
              SizedBox(
                width: 190,
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 190,
                      height: 190,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        backgroundColor: colorScheme.primaryContainer,
                      ),
                    ),
                    Text(
                      _formatTime(_remainingSeconds),
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                _remainingSeconds == 0
                    ? 'Well done. Take one more gentle breath before continuing.'
                    : widget.exercise.steps[stepIndex],
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: _isRunning ? 'Pause' : (_remainingSeconds == 0 ? 'Restart' : 'Start'),
                    icon: _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    onPressed: _toggleTimer,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SecondaryButton(
                    label: 'Stop',
                    icon: Icons.stop_rounded,
                    onPressed: _stop,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () {
                _timer?.cancel();
                Navigator.of(context).pop();
              },
              child: const Text('Exit Exercise'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomTimerCard extends StatefulWidget {
  const _CustomTimerCard();

  @override
  State<_CustomTimerCard> createState() => _CustomTimerCardState();
}

class _CustomTimerCardState extends State<_CustomTimerCard> {
  double _minutes = 3;
  int _remainingSeconds = 180;
  bool _running = false;
  Timer? _timer;
  bool _completed = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startPause() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = (_minutes.round() * 60);
      _completed = false;
    }
    setState(() { _running = true; _completed = false; });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() { _remainingSeconds = 0; _running = false; _completed = true; });
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _completed = false;
      _remainingSeconds = _minutes.round() * 60;
    });
  }

  String _fmt(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text('Personal Break Timer', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Choose a short break length that feels right for you.'),
          const SizedBox(height: AppSpacing.sm),
          if (!_running && !_completed)
            Row(
              children: [
                const Text('Minutes:'),
                Expanded(
                  child: Slider(
                    value: _minutes,
                    min: 1,
                    max: 15,
                    divisions: 14,
                    label: '${_minutes.round()} min',
                    onChanged: (v) {
                      setState(() {
                        _minutes = v;
                        _remainingSeconds = v.round() * 60;
                      });
                    },
                  ),
                ),
                Text('${_minutes.round()} min'),
              ],
            ),
          Center(
            child: Text(
              _fmt(_remainingSeconds),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          if (_completed) ...[
            const SizedBox(height: 8),
            Center(
              child: Text('Break complete. Nice work taking time for yourself.',
                  style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: PrimaryButton(label: _running ? 'Pause' : 'Start', onPressed: _startPause)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: SecondaryButton(label: 'Reset', onPressed: _reset)),
            ],
          ),
        ],
      ),
    );
  }
}
