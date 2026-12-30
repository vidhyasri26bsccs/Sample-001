import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../repositories/auth_repository.dart';
import '../repositories/storage_repository.dart';
import '../services/notification_service.dart';

class AppState extends ChangeNotifier {
  final AuthRepository authRepository;
  final StorageRepository storageRepository;
  final NotificationService notificationService;

  bool isLoading = true;
  String? errorMessage;

  UserProfile? currentUser;
  AppPreferences preferences = const AppPreferences();
  List<RespiteEntry> respiteEntries = [];
  List<CareTask> tasks = [];
  SelfCheckResult? lastSelfCheck;
  List<SelfCheckResult> selfCheckHistory = [];
  List<CommunityPost> communityPosts = [];

  int currentTabIndex = 0;

  static const List<String> familyMembers = [
    'Me',
    'Sister (Maya)',
    'Brother (Sam)',
    'Aunt (Elena)',
    'Neighbor (Jo)',
  ];

  static const List<RelaxationExercise> relaxationLibrary = [
    RelaxationExercise(
      id: 'ex_box_breathing',
      title: 'Guided Box Breathing',
      category: 'Breathing',
      description: 'A calm four-part breathing rhythm to ease tension quickly.',
      durationSeconds: 120,
      icon: Icons.air_rounded,
      isBreathing: true,
      steps: [
        'Sit comfortably and relax your shoulders away from your ears.',
        'Inhale gently through your nose for 4 seconds.',
        'Hold your breath softly for 4 seconds.',
        'Exhale slowly through your mouth for 4 seconds.',
        'Rest empty for 4 seconds, then repeat at your own pace.',
      ],
    ),
    RelaxationExercise(
      id: 'ex_54321',
      title: '5-4-3-2-1 Grounding',
      category: 'Mindfulness',
      description: 'Bring your attention back to the present room calmly.',
      durationSeconds: 180,
      icon: Icons.spa_rounded,
      steps: [
        'Notice 5 things you can see around you.',
        'Notice 4 things you can physically feel (chair, floor, fabric).',
        'Notice 3 things you can hear in the background.',
        'Notice 2 things you can smell, or recall a comforting scent.',
        'Notice 1 thing you appreciate about your effort today.',
      ],
    ),
    RelaxationExercise(
      id: 'ex_positive_reflection',
      title: 'Positive Reflection',
      category: 'Positive Reflection',
      description: 'A gentle moment to notice what you did well today.',
      durationSeconds: 120,
      icon: Icons.favorite_rounded,
      steps: [
        'Take a slow breath and soften your shoulders.',
        'Think of one caring thing you did today, no matter how small.',
        'Name one strength you used to get through a hard moment.',
        'Offer yourself a kind phrase, like “I am doing my best.”',
        'Notice how it feels to give yourself a little credit.',
      ],
    ),
    RelaxationExercise(
      id: 'ex_tea_pause',
      title: 'Mindful Tea Pause',
      category: 'Short Break',
      description: 'A quiet 2-minute reset while stretching or sipping water.',
      durationSeconds: 120,
      icon: Icons.local_cafe_rounded,
      steps: [
        'Pause your tasks and place both feet flat on the floor.',
        'Roll your shoulders back slowly three times.',
        'Take a slow sip of water or tea and notice the warmth.',
        'Unclench your jaw and soften your gaze.',
        'Remind yourself: caring for yourself supports your loved one too.',
      ],
    ),
  ];

  AppState({
    required this.authRepository,
    required this.storageRepository,
    required this.notificationService,
  });

  Future<void> initialize() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await notificationService.initialize();
      currentUser = await authRepository.getCurrentSession();
      preferences = await storageRepository.loadPreferences();
      respiteEntries = await storageRepository.loadRespiteEntries();
      tasks = await storageRepository.loadTasks();
      lastSelfCheck = await storageRepository.loadSelfCheck();
      selfCheckHistory = await storageRepository.loadSelfCheckHistory();
      communityPosts = await storageRepository.loadCommunityPosts();

      if (selfCheckHistory.isEmpty && lastSelfCheck != null) {
        selfCheckHistory = [lastSelfCheck!];
      }
      if (communityPosts.isEmpty) {
        communityPosts = _seedCommunityPosts();
        await storageRepository.saveCommunityPosts(communityPosts);
      }
    } catch (e) {
      errorMessage = 'Could not load saved data. Tap retry to try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<CommunityPost> _seedCommunityPosts() {
    final now = DateTime.now();
    return [
      CommunityPost(
        id: 'seed_1',
        authorId: 'community_1',
        authorName: 'Priya N.',
        title: 'Short breaks really do help',
        message: 'Even a 15-minute walk while my brother sits with Dad resets my whole afternoon. Wishing everyone a gentle week.',
        category: 'Encouragement',
        createdAt: now.subtract(const Duration(hours: 6)),
        supportCount: 3,
        comments: [
          PostComment(id: 'c1', authorName: 'Maya', message: 'This is such a good reminder. Thank you for sharing.', createdAt: now.subtract(const Duration(hours: 5))),
        ],
      ),
      CommunityPost(
        id: 'seed_2',
        authorId: 'community_2',
        authorName: 'David K.',
        title: 'Simple Sunday task checklist',
        message: 'We started sharing a short weekly list for groceries and laundry. Having clear owners reduced so much stress.',
        category: 'Routines',
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
        supportCount: 2,
      ),
    ];
  }

  void setTabIndex(int index) {
    if (index == currentTabIndex) return;
    currentTabIndex = index;
    notifyListeners();
  }

  // --- Auth ---
  Future<void> signIn(String email, String password) async {
    currentUser = await authRepository.signIn(email: email, password: password);
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) async {
    currentUser = await authRepository.register(
      displayName: name,
      email: email,
      password: password,
    );
    notifyListeners();
  }

  Future<void> continueAsDemoGuest() async {
    currentUser = await authRepository.continueAsDemoGuest();
    notifyListeners();
  }

  Future<void> updateDisplayName(String name) async {
    final user = currentUser;
    if (user == null) return;
    await authRepository.updateDisplayName(user, name);
    currentUser = user.copyWith(displayName: name.trim());
    notifyListeners();
  }

  Future<void> signOut() async {
    await authRepository.signOut();
    currentUser = null;
    currentTabIndex = 0;
    notifyListeners();
  }

  // --- Preferences ---
  Future<void> setThemeMode(ThemeMode mode) async {
    preferences = preferences.copyWith(themeMode: mode);
    notifyListeners();
    await storageRepository.savePreferences(preferences);
  }

  Future<void> setRespiteReminders(bool enabled) async {
    if (enabled) {
      await notificationService.requestPermissions();
    } else {
      for (final entry in respiteEntries) {
        await notificationService.cancelReminder('respite_${entry.id}');
      }
    }
    preferences = preferences.copyWith(respiteRemindersEnabled: enabled);
    notifyListeners();
    await storageRepository.savePreferences(preferences);
  }

  Future<void> setTaskReminders(bool enabled) async {
    if (enabled) {
      await notificationService.requestPermissions();
    } else {
      for (final task in tasks) {
        await notificationService.cancelReminder('task_${task.id}');
      }
    }
    preferences = preferences.copyWith(taskRemindersEnabled: enabled);
    notifyListeners();
    await storageRepository.savePreferences(preferences);
  }

  // --- Respite ---
  List<RespiteEntry> get upcomingRespite {
    final list = respiteEntries
        .where((e) => !e.isPast && e.status != RespiteStatus.cancelled)
        .toList();
    list.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return list;
  }

  List<RespiteEntry> get pastRespite {
    final list = respiteEntries
        .where((e) => e.isPast || e.status == RespiteStatus.cancelled)
        .toList();
    list.sort((a, b) => b.startDateTime.compareTo(a.startDateTime));
    return list;
  }

  Future<void> addOrUpdateRespite(RespiteEntry entry) async {
    final idx = respiteEntries.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      respiteEntries[idx] = entry;
    } else {
      respiteEntries.add(entry);
    }
    await storageRepository.saveRespiteEntries(respiteEntries);
    final shouldRemind = preferences.respiteRemindersEnabled &&
        entry.reminderEnabled &&
        entry.status == RespiteStatus.upcoming;
    if (shouldRemind) {
      final when = entry.startDateTime.subtract(Duration(minutes: entry.reminderMinutesBefore));
      await notificationService.scheduleReminder(
        key: 'respite_${entry.id}',
        title: 'Respite break: ${entry.activity}',
        body: 'Your break starts in ${entry.reminderMinutesBefore} minutes. Take this time for yourself.',
        scheduledAt: when.isAfter(DateTime.now()) ? when : entry.startDateTime,
        channelId: NotificationService.respiteChannelId,
        channelName: 'Respite Reminders',
      );
    } else {
      await notificationService.cancelReminder('respite_${entry.id}');
    }
    notifyListeners();
  }

  Future<void> deleteRespite(String id) async {
    respiteEntries.removeWhere((e) => e.id == id);
    await storageRepository.saveRespiteEntries(respiteEntries);
    await notificationService.cancelReminder('respite_$id');
    notifyListeners();
  }

  // --- Tasks ---
  List<CareTask> filteredTasks(TaskFilter filter) {
    final list = switch (filter) {
      TaskFilter.pending => tasks.where((t) => t.status == TaskStatus.pending).toList(),
      TaskFilter.inProgress => tasks.where((t) => t.status == TaskStatus.inProgress).toList(),
      TaskFilter.completed => tasks.where((t) => t.status == TaskStatus.completed).toList(),
      TaskFilter.all => tasks.toList(),
    };
    list.sort((a, b) {
      final priorityOrder = {TaskPriority.high: 0, TaskPriority.medium: 1, TaskPriority.low: 2};
      final p = (priorityOrder[a.priority] ?? 1).compareTo(priorityOrder[b.priority] ?? 1);
      if (p != 0) return p;
      return a.dueDateTime.compareTo(b.dueDateTime);
    });
    return list;
  }

  List<CareTask> get upcomingTasks {
    final list = tasks.where((t) => !t.isCompleted).toList();
    list.sort((a, b) => a.dueDateTime.compareTo(b.dueDateTime));
    return list;
  }

  Future<void> addOrUpdateTask(CareTask task) async {
    final idx = tasks.indexWhere((t) => t.id == task.id);
    if (idx >= 0) {
      tasks[idx] = task;
    } else {
      tasks.add(task);
    }
    await storageRepository.saveTasks(tasks);
    if (preferences.taskRemindersEnabled && !task.isCompleted) {
      await notificationService.scheduleReminder(
        key: 'task_${task.id}',
        title: 'Care task: ${task.title}',
        body: 'Assigned to ${task.assignee}',
        scheduledAt: task.dueDateTime,
        channelId: NotificationService.taskChannelId,
        channelName: 'Task Reminders',
      );
    } else {
      await notificationService.cancelReminder('task_${task.id}');
    }
    notifyListeners();
  }

  Future<void> updateTaskStatus(String id, TaskStatus status) async {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final updated = tasks[idx].copyWith(status: status, updatedAt: DateTime.now());
    await addOrUpdateTask(updated);
  }

  Future<void> toggleTaskCompletion(String id) async {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final current = tasks[idx];
    final next = current.isCompleted ? TaskStatus.pending : TaskStatus.completed;
    await updateTaskStatus(id, next);
  }

  Future<void> deleteTask(String id) async {
    tasks.removeWhere((t) => t.id == id);
    await storageRepository.saveTasks(tasks);
    await notificationService.cancelReminder('task_$id');
    notifyListeners();
  }

  // --- Self-Check ---
  Future<void> saveSelfCheck(SelfCheckResult result) async {
    lastSelfCheck = result;
    selfCheckHistory.insert(0, result);
    await storageRepository.saveSelfCheck(result);
    await storageRepository.saveSelfCheckHistory(selfCheckHistory);
    notifyListeners();
  }

  Future<void> clearSelfCheck() async {
    lastSelfCheck = null;
    selfCheckHistory = [];
    await storageRepository.clearSelfCheckHistory();
    notifyListeners();
  }

  // --- Community ---
  Future<void> addCommunityPost({
    required String title,
    required String message,
    required String category,
  }) async {
    final user = currentUser;
    if (user == null) return;
    final post = CommunityPost(
      id: 'post_${DateTime.now().microsecondsSinceEpoch}',
      authorId: user.id,
      authorName: user.displayName,
      title: title.trim(),
      message: message.trim(),
      category: category.trim().isEmpty ? 'Support' : category.trim(),
      createdAt: DateTime.now(),
    );
    communityPosts.insert(0, post);
    await storageRepository.saveCommunityPosts(communityPosts);
    notifyListeners();
  }

  Future<void> reportPost(String postId) async {
    final idx = communityPosts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;
    communityPosts[idx] = communityPosts[idx].copyWith(
      moderationStatus: ModerationStatus.underReview,
      reportedByMe: true,
    );
    await storageRepository.saveCommunityPosts(communityPosts);
    notifyListeners();
  }

  Future<void> toggleSupport(String postId) async {
    final idx = communityPosts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;
    final post = communityPosts[idx];
    final supported = !post.supportedByMe;
    communityPosts[idx] = post.copyWith(
      supportedByMe: supported,
      supportCount: (post.supportCount + (supported ? 1 : -1)).clamp(0, 9999),
    );
    await storageRepository.saveCommunityPosts(communityPosts);
    notifyListeners();
  }

  Future<void> addComment(String postId, String message) async {
    final idx = communityPosts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;
    final user = currentUser;
    final comment = PostComment(
      id: 'c_${DateTime.now().microsecondsSinceEpoch}',
      authorName: user?.displayName ?? 'Caregiver',
      message: message.trim(),
      createdAt: DateTime.now(),
    );
    final post = communityPosts[idx];
    communityPosts[idx] = post.copyWith(comments: [...post.comments, comment]);
    await storageRepository.saveCommunityPosts(communityPosts);
    notifyListeners();
  }

  Future<void> deleteOwnPost(String postId) async {
    final user = currentUser;
    if (user == null) return;
    communityPosts.removeWhere((p) => p.id == postId && p.authorId == user.id);
    await storageRepository.saveCommunityPosts(communityPosts);
    notifyListeners();
  }
}
