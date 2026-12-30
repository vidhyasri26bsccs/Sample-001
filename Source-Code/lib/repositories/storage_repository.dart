import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class StorageRepository {
  static const String _respiteKey = 'cc_respite_entries_v1';
  static const String _tasksKey = 'cc_tasks_v1';
  static const String _selfCheckKey = 'cc_self_check_v1';
  static const String _selfCheckHistoryKey = 'cc_self_check_history_v1';
  static const String _postsKey = 'cc_community_posts_v1';
  static const String _prefsKey = 'cc_app_preferences_v1';

  Future<List<RespiteEntry>> loadRespiteEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_respiteKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(RespiteEntry.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveRespiteEntries(List<RespiteEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _respiteKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<CareTask>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_tasksKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(CareTask.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveTasks(List<CareTask> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _tasksKey,
      jsonEncode(tasks.map((e) => e.toJson()).toList()),
    );
  }

  Future<SelfCheckResult?> loadSelfCheck() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_selfCheckKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return SelfCheckResult.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveSelfCheck(SelfCheckResult result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selfCheckKey, jsonEncode(result.toJson()));
  }

  Future<void> clearSelfCheck() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_selfCheckKey);
  }

  Future<List<SelfCheckResult>> loadSelfCheckHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_selfCheckHistoryKey);
    if (raw == null || raw.isEmpty) {
      // Migrate single result if present
      final single = await loadSelfCheck();
      return single == null ? [] : [single];
    }
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(SelfCheckResult.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveSelfCheckHistory(List<SelfCheckResult> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _selfCheckHistoryKey,
      jsonEncode(history.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearSelfCheckHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_selfCheckHistoryKey);
    await prefs.remove(_selfCheckKey);
  }

  Future<List<CommunityPost>> loadCommunityPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_postsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(CommunityPost.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveCommunityPosts(List<CommunityPost> posts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _postsKey,
      jsonEncode(posts.map((e) => e.toJson()).toList()),
    );
  }

  Future<AppPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const AppPreferences();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppPreferences.fromJson(decoded);
      }
    } catch (_) {}
    return const AppPreferences();
  }

  Future<void> savePreferences(AppPreferences preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(preferences.toJson()));
  }
}
