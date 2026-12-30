import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class AuthRepository {
  static const String _usersKey = 'cc_demo_users_v1';
  static const String _sessionKey = 'cc_demo_session_v1';

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt::$password');
    return sha256.convert(bytes).toString();
  }

  Future<Map<String, dynamic>> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  Future<void> _saveUsers(Map<String, dynamic> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  Future<UserProfile?> getCurrentSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserProfile.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<UserProfile> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _loadUsers();
    if (users.containsKey(normalizedEmail)) {
      throw AuthException('An account with this email already exists.');
    }

    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final profile = UserProfile(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
      displayName: displayName.trim(),
      email: normalizedEmail,
      isDemo: true,
    );

    users[normalizedEmail] = {
      'profile': profile.toJson(),
      'salt': salt,
      'passwordHash': hash,
    };
    await _saveUsers(users);
    await _saveSession(profile);
    return profile;
  }

  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _loadUsers();
    final record = users[normalizedEmail];
    if (record is! Map<String, dynamic>) {
      throw AuthException('No local demo account found for that email.');
    }

    final salt = record['salt']?.toString() ?? '';
    final expectedHash = record['passwordHash']?.toString() ?? '';
    final actualHash = _hashPassword(password, salt);

    if (actualHash != expectedHash) {
      throw AuthException('Incorrect email or password.');
    }

    final profileJson = record['profile'];
    if (profileJson is! Map<String, dynamic>) {
      throw AuthException('Account record is corrupted. Please re-register.');
    }
    final profile = UserProfile.fromJson(profileJson);
    await _saveSession(profile);
    return profile;
  }

  Future<UserProfile> continueAsDemoGuest() async {
    final profile = const UserProfile(
      id: 'demo_guest',
      displayName: 'Alex (Demo)',
      email: 'demo@caregivercare.local',
      isDemo: true,
    );
    await _saveSession(profile);
    return profile;
  }

  Future<void> updateDisplayName(UserProfile user, String newName) async {
    final updated = user.copyWith(displayName: newName.trim());
    await _saveSession(updated);
    final users = await _loadUsers();
    final normalizedEmail = user.email.trim().toLowerCase();
    final record = users[normalizedEmail];
    if (record is Map<String, dynamic>) {
      record['profile'] = updated.toJson();
      users[normalizedEmail] = record;
      await _saveUsers(users);
    }
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<void> _saveSession(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(profile.toJson()));
  }
}
