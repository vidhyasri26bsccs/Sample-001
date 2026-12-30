import 'package:material_ui/material_ui.dart';

enum RespiteStatus { upcoming, completed, cancelled }

enum TaskStatus { pending, inProgress, completed }

enum TaskPriority { low, medium, high }

enum TaskFilter { pending, inProgress, completed, all }

enum ModerationStatus { published, underReview }

class UserProfile {
  final String id;
  final String displayName;
  final String email;
  final bool isDemo;

  const UserProfile({
    required this.id,
    required this.displayName,
    required this.email,
    this.isDemo = true,
  });

  UserProfile copyWith({
    String? id,
    String? displayName,
    String? email,
    bool? isDemo,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      isDemo: isDemo ?? this.isDemo,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'email': email,
    'isDemo': isDemo,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? 'demo-user',
      displayName: json['displayName']?.toString() ?? 'Caregiver',
      email: json['email']?.toString() ?? '',
      isDemo: json['isDemo'] as bool? ?? true,
    );
  }
}

class RespiteEntry {
  final String id;
  final DateTime date;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final String activity;
  final String notes;
  final DateTime createdAt;
  final RespiteStatus status;
  final int reminderMinutesBefore;
  final bool reminderEnabled;

  const RespiteEntry({
    required this.id,
    required this.date,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.activity,
    required this.notes,
    required this.createdAt,
    this.status = RespiteStatus.upcoming,
    this.reminderMinutesBefore = 30,
    this.reminderEnabled = true,
  });

  TimeOfDay get startTime => TimeOfDay(hour: startHour, minute: startMinute);
  TimeOfDay get endTime => TimeOfDay(hour: endHour, minute: endMinute);

  DateTime get startDateTime =>
      DateTime(date.year, date.month, date.day, startHour, startMinute);

  DateTime get endDateTime =>
      DateTime(date.year, date.month, date.day, endHour, endMinute);

  bool get isPast => endDateTime.isBefore(DateTime.now());

  static bool isEndAfterStart(TimeOfDay start, TimeOfDay end) {
    final startTotal = start.hour * 60 + start.minute;
    final endTotal = end.hour * 60 + end.minute;
    return endTotal > startTotal;
  }

  RespiteEntry copyWith({
    String? id,
    DateTime? date,
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    String? activity,
    String? notes,
    DateTime? createdAt,
    RespiteStatus? status,
    int? reminderMinutesBefore,
    bool? reminderEnabled,
  }) {
    return RespiteEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      startHour: startHour ?? this.startHour,
      startMinute: startMinute ?? this.startMinute,
      endHour: endHour ?? this.endHour,
      endMinute: endMinute ?? this.endMinute,
      activity: activity ?? this.activity,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      reminderMinutesBefore: reminderMinutesBefore ?? this.reminderMinutesBefore,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'startHour': startHour,
    'startMinute': startMinute,
    'endHour': endHour,
    'endMinute': endMinute,
    'activity': activity,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'reminderMinutesBefore': reminderMinutesBefore,
    'reminderEnabled': reminderEnabled,
  };

  factory RespiteEntry.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'upcoming';
    return RespiteEntry(
      id: json['id']?.toString() ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      startHour: (json['startHour'] as num?)?.toInt() ?? 10,
      startMinute: (json['startMinute'] as num?)?.toInt() ?? 0,
      endHour: (json['endHour'] as num?)?.toInt() ?? 11,
      endMinute: (json['endMinute'] as num?)?.toInt() ?? 0,
      activity: json['activity']?.toString() ?? 'Personal Break',
      notes: json['notes']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      status: RespiteStatus.values.firstWhere(
        (e) => e.name == statusName,
        orElse: () => RespiteStatus.upcoming,
      ),
      reminderMinutesBefore: (json['reminderMinutesBefore'] as num?)?.toInt() ?? 30,
      reminderEnabled: json['reminderEnabled'] as bool? ?? true,
    );
  }
}

class CareTask {
  final String id;
  final String title;
  final String description;
  final DateTime dueDateTime;
  final String assignee;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CareTask({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDateTime,
    required this.assignee,
    this.status = TaskStatus.pending,
    this.priority = TaskPriority.medium,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCompleted => status == TaskStatus.completed;

  bool get isDueSoon {
    if (isCompleted) return false;
    final now = DateTime.now();
    return dueDateTime.isBefore(now.add(const Duration(hours: 24))) &&
        dueDateTime.isAfter(now.subtract(const Duration(days: 1)));
  }

  CareTask copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDateTime,
    String? assignee,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CareTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDateTime: dueDateTime ?? this.dueDateTime,
      assignee: assignee ?? this.assignee,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'dueDateTime': dueDateTime.toIso8601String(),
    'assignee': assignee,
    'status': status.name,
    'priority': priority.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory CareTask.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'pending';
    // Backward compat: old "todo" maps to pending
    final normalizedStatus = statusName == 'todo' ? 'pending' : statusName;
    final priorityName = json['priority']?.toString() ?? 'medium';
    return CareTask(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled Task',
      description: json['description']?.toString() ?? '',
      dueDateTime:
          DateTime.tryParse(json['dueDateTime']?.toString() ?? '') ??
          DateTime.now().add(const Duration(days: 1)),
      assignee: json['assignee']?.toString() ?? 'Me',
      status: TaskStatus.values.firstWhere(
        (e) => e.name == normalizedStatus,
        orElse: () => TaskStatus.pending,
      ),
      priority: TaskPriority.values.firstWhere(
        (e) => e.name == priorityName,
        orElse: () => TaskPriority.medium,
      ),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class SelfCheckResult {
  final int stressLevel; // 1 (low) - 5 (high)
  final int restLevel; // 1 (poor) - 5 (well rested)
  final int supportLevel; // 1 (isolated) - 5 (supported)
  final DateTime completedAt;

  const SelfCheckResult({
    required this.stressLevel,
    required this.restLevel,
    required this.supportLevel,
    required this.completedAt,
  });

  int get loadScore => stressLevel + (6 - restLevel) + (6 - supportLevel);

  String get category {
    if (loadScore >= 11) return 'High Support Needed';
    if (loadScore >= 7) return 'Steady but Stretched';
    return 'Feeling Supported';
  }

  String get summaryTitle {
    if (loadScore >= 11) {
      return 'You may be carrying a lot right now.';
    } else if (loadScore >= 7) {
      return 'You are balancing steady responsibilities.';
    }
    return 'You appear to have supportive momentum right now.';
  }

  String get summaryBody {
    if (loadScore >= 11) {
      return 'Your answers suggest a heavier caregiving load lately. A small break or asking for help could make a real difference.';
    } else if (loadScore >= 7) {
      return 'You are managing a lot. Gentle routines and short pauses can help you stay steady.';
    }
    return 'Your responses suggest you have some support and balance. Keep protecting small moments of rest.';
  }

  List<String> get suggestions {
    final items = <String>[];
    if (stressLevel >= 4) {
      items.add('Try a 2-minute breathing exercise or a short grounding pause today.');
    }
    if (restLevel <= 2) {
      items.add('Schedule a short respite break so you can truly rest, even briefly.');
    }
    if (supportLevel <= 2) {
      items.add('Consider sharing one task with a family member or reaching out in the community.');
    }
    if (items.isEmpty) {
      items.add('Keep protecting small moments of calm and acknowledge the care you give each day.');
      items.add('A short mindful pause can help you recharge before the next task.');
    }
    return items;
  }

  Map<String, dynamic> toJson() => {
    'stressLevel': stressLevel,
    'restLevel': restLevel,
    'supportLevel': supportLevel,
    'completedAt': completedAt.toIso8601String(),
  };

  factory SelfCheckResult.fromJson(Map<String, dynamic> json) {
    return SelfCheckResult(
      stressLevel: (json['stressLevel'] as num?)?.toInt() ?? 3,
      restLevel: (json['restLevel'] as num?)?.toInt() ?? 3,
      supportLevel: (json['supportLevel'] as num?)?.toInt() ?? 3,
      completedAt:
          DateTime.tryParse(json['completedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class RelaxationExercise {
  final String id;
  final String title;
  final String category;
  final String description;
  final int durationSeconds;
  final List<String> steps;
  final IconData icon;
  final bool isBreathing;

  const RelaxationExercise({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.durationSeconds,
    required this.steps,
    this.icon = Icons.self_improvement_rounded,
    this.isBreathing = false,
  });

  String get durationLabel {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    if (minutes == 0) return '${seconds}s';
    if (seconds == 0) return '$minutes min';
    return '$minutes min ${seconds}s';
  }
}

class PostComment {
  final String id;
  final String authorName;
  final String message;
  final DateTime createdAt;

  const PostComment({
    required this.id,
    required this.authorName,
    required this.message,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorName': authorName,
    'message': message,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PostComment.fromJson(Map<String, dynamic> json) {
    return PostComment(
      id: json['id']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? 'Caregiver',
      message: json['message']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class CommunityPost {
  final String id;
  final String authorId;
  final String authorName;
  final String title;
  final String message;
  final String category;
  final DateTime createdAt;
  final ModerationStatus moderationStatus;
  final bool reportedByMe;
  final int supportCount;
  final bool supportedByMe;
  final List<PostComment> comments;

  const CommunityPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.title,
    required this.message,
    required this.category,
    required this.createdAt,
    this.moderationStatus = ModerationStatus.published,
    this.reportedByMe = false,
    this.supportCount = 0,
    this.supportedByMe = false,
    this.comments = const [],
  });

  CommunityPost copyWith({
    ModerationStatus? moderationStatus,
    bool? reportedByMe,
    int? supportCount,
    bool? supportedByMe,
    List<PostComment>? comments,
  }) {
    return CommunityPost(
      id: id,
      authorId: authorId,
      authorName: authorName,
      title: title,
      message: message,
      category: category,
      createdAt: createdAt,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      reportedByMe: reportedByMe ?? this.reportedByMe,
      supportCount: supportCount ?? this.supportCount,
      supportedByMe: supportedByMe ?? this.supportedByMe,
      comments: comments ?? this.comments,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'authorName': authorName,
    'title': title,
    'message': message,
    'category': category,
    'createdAt': createdAt.toIso8601String(),
    'moderationStatus': moderationStatus.name,
    'reportedByMe': reportedByMe,
    'supportCount': supportCount,
    'supportedByMe': supportedByMe,
    'comments': comments.map((c) => c.toJson()).toList(),
  };

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final modName = json['moderationStatus']?.toString() ?? 'published';
    final rawComments = json['comments'];
    return CommunityPost(
      id: json['id']?.toString() ?? '',
      authorId: json['authorId']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? 'Community Member',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Support',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      moderationStatus: ModerationStatus.values.firstWhere(
        (e) => e.name == modName,
        orElse: () => ModerationStatus.published,
      ),
      reportedByMe: json['reportedByMe'] as bool? ?? false,
      supportCount: (json['supportCount'] as num?)?.toInt() ?? 0,
      supportedByMe: json['supportedByMe'] as bool? ?? false,
      comments: rawComments is List
          ? rawComments.whereType<Map<String, dynamic>>().map(PostComment.fromJson).toList()
          : const [],
    );
  }
}

class AppPreferences {
  final ThemeMode themeMode;
  final bool respiteRemindersEnabled;
  final bool taskRemindersEnabled;

  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.respiteRemindersEnabled = true,
    this.taskRemindersEnabled = true,
  });

  AppPreferences copyWith({
    ThemeMode? themeMode,
    bool? respiteRemindersEnabled,
    bool? taskRemindersEnabled,
  }) {
    return AppPreferences(
      themeMode: themeMode ?? this.themeMode,
      respiteRemindersEnabled:
          respiteRemindersEnabled ?? this.respiteRemindersEnabled,
      taskRemindersEnabled: taskRemindersEnabled ?? this.taskRemindersEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'respiteRemindersEnabled': respiteRemindersEnabled,
    'taskRemindersEnabled': taskRemindersEnabled,
  };

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    final modeName = json['themeMode']?.toString() ?? 'system';
    return AppPreferences(
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == modeName,
        orElse: () => ThemeMode.system,
      ),
      respiteRemindersEnabled: json['respiteRemindersEnabled'] as bool? ?? true,
      taskRemindersEnabled: json['taskRemindersEnabled'] as bool? ?? true,
    );
  }
}
