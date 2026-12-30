import 'package:caregiver_care/main.dart';
import 'package:caregiver_care/models/models.dart';
import 'package:caregiver_care/repositories/auth_repository.dart';
import 'package:caregiver_care/repositories/storage_repository.dart';
import 'package:caregiver_care/services/notification_service.dart';
import 'package:caregiver_care/state/app_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Respite validation', () {
    test('isEndAfterStart returns true when end is after start', () {
      expect(
        RespiteEntry.isEndAfterStart(
          const TimeOfDay(hour: 9, minute: 0),
          const TimeOfDay(hour: 10, minute: 30),
        ),
        isTrue,
      );
    });

    test('isEndAfterStart returns false when end equals or precedes start', () {
      expect(
        RespiteEntry.isEndAfterStart(
          const TimeOfDay(hour: 14, minute: 0),
          const TimeOfDay(hour: 14, minute: 0),
        ),
        isFalse,
      );
      expect(
        RespiteEntry.isEndAfterStart(
          const TimeOfDay(hour: 15, minute: 0),
          const TimeOfDay(hour: 14, minute: 30),
        ),
        isFalse,
      );
    });
  });

  group('AppState tasks, filtering, and persistence', () {
    test('filters pending, inProgress, and completed tasks accurately', () async {
      final state = AppState(
        authRepository: AuthRepository(),
        storageRepository: StorageRepository(),
        notificationService: NotificationService(),
      );
      await state.initialize();

      final now = DateTime.now();
      await state.addOrUpdateTask(
        CareTask(
          id: 't1',
          title: 'Morning meds',
          description: '',
          dueDateTime: now.add(const Duration(hours: 2)),
          assignee: 'Me',
          priority: TaskPriority.high,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await state.addOrUpdateTask(
        CareTask(
          id: 't2',
          title: 'Grocery run',
          description: '',
          dueDateTime: now.add(const Duration(days: 3)),
          assignee: 'Brother (Sam)',
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(state.filteredTasks(TaskFilter.pending).length, 2);
      expect(state.filteredTasks(TaskFilter.inProgress).length, 0);
      expect(state.filteredTasks(TaskFilter.completed).length, 0);

      await state.updateTaskStatus('t2', TaskStatus.inProgress);
      expect(state.filteredTasks(TaskFilter.pending).length, 1);
      expect(state.filteredTasks(TaskFilter.inProgress).length, 1);

      await state.toggleTaskCompletion('t1');
      expect(state.filteredTasks(TaskFilter.pending).length, 0);
      expect(state.filteredTasks(TaskFilter.completed).length, 1);
    });

    test('persists theme preference across state reloads', () async {
      final state = AppState(
        authRepository: AuthRepository(),
        storageRepository: StorageRepository(),
        notificationService: NotificationService(),
      );
      await state.initialize();
      await state.setThemeMode(ThemeMode.dark);

      final reloaded = AppState(
        authRepository: AuthRepository(),
        storageRepository: StorageRepository(),
        notificationService: NotificationService(),
      );
      await reloaded.initialize();
      expect(reloaded.preferences.themeMode, ThemeMode.dark);
    });
  });

  group('CaregiverCare widget flow', () {
    testWidgets('shows welcome screen and enters 5-tab shell on Get Started', (
      tester,
    ) async {
      final state = AppState(
        authRepository: AuthRepository(),
        storageRepository: StorageRepository(),
        notificationService: NotificationService(),
      );
      await state.initialize();

      await tester.pumpWidget(CaregiverCareApp(appState: state));
      await tester.pumpAndSettle();

      expect(find.text('CaregiverCare'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      final navBar = find.byType(NavigationBar);
      expect(navBar, findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Home')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Respite')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Tasks')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Community')), findsOneWidget);
      expect(find.descendant(of: navBar, matching: find.text('Profile')), findsOneWidget);

      await tester.tap(find.descendant(of: navBar, matching: find.text('Tasks')));
      await tester.pumpAndSettle();
      expect(find.text('Caregiving Tasks'), findsOneWidget);
    });

    testWidgets('auth form shows validation errors for invalid input', (
      tester,
    ) async {
      final state = AppState(
        authRepository: AuthRepository(),
        storageRepository: StorageRepository(),
        notificationService: NotificationService(),
      );
      await state.initialize();

      await tester.pumpWidget(CaregiverCareApp(appState: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign In / Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address.'), findsOneWidget);
      expect(find.text('Password must be at least 6 characters.'), findsOneWidget);
    });
  });
}
