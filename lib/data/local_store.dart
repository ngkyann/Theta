import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/achievement.dart';
import '../models/chat_message.dart';
import '../models/daily_progress.dart';
import '../models/learning_goal.dart';
import '../models/learning_session.dart';
import '../models/reward_ledger.dart';
import '../models/tracked_app.dart';
import '../models/usage_daily.dart';

/// Versioned local persistence store with schema migration from legacy `theta_rules`.
class LocalStore {
  LocalStore(this._prefs);

  static const int currentSchemaVersion = 1;

  static const _kSchemaVersion = 'theta_schema_version';
  static const _kLegacyRules = 'theta_rules';
  static const _kTrackedApps = 'theta_tracked_apps_v1';
  static const _kUsageDaily = 'theta_usage_daily_v1';
  static const _kGoals = 'theta_goals_v1';
  static const _kSessions = 'theta_sessions_v1';
  static const _kActiveDraft = 'theta_active_session_draft_v1';
  static const _kDailyProgress = 'theta_daily_progress_v1';
  static const _kLedger = 'theta_reward_ledger_v1';
  static const _kStreakWallet = 'theta_streak_wallet_v1';
  static const _kAchievements = 'theta_achievements_v1';
  static const _kChatHistory = 'theta_chat_history_v1';
  static const _kSettings = 'theta_settings_v1';

  final SharedPreferences _prefs;

  static Future<LocalStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    final store = LocalStore(prefs);
    await store.migrateIfNeeded();
    return store;
  }

  /// Migrates legacy `theta_rules` into `theta_tracked_apps_v1` cleanly once.
  Future<void> migrateIfNeeded() async {
    final version = _prefs.getInt(_kSchemaVersion) ?? 0;
    if (version >= currentSchemaVersion) return;

    if (version < 1) {
      final legacyRaw = _prefs.getString(_kLegacyRules);
      if (legacyRaw != null &&
          legacyRaw.isNotEmpty &&
          !_prefs.containsKey(_kTrackedApps)) {
        try {
          final decoded = jsonDecode(legacyRaw);
          if (decoded is List) {
            final migrated = <String, TrackedApp>{};
            for (final item in decoded) {
              if (item is! Map) continue;
              final pkg = item['packageName'] as String? ?? '';
              final name = item['name'] as String? ?? pkg;
              if (pkg.isEmpty) continue;
              migrated[pkg] = TrackedApp(
                packageName: pkg,
                displayName: name,
                category: AppCategory.suggestFor(name: name, packageName: pkg),
                isTracked: true,
                rule: AppLimitRule(
                  mode: AppRuleMode.fromCode(item['mode'] as int?),
                  value: item['value'] as String? ?? '22:00',
                ),
              );
            }
            if (migrated.isNotEmpty) {
              await saveTrackedApps(migrated);
            }
          }
        } catch (_) {
          // Ignore malformed legacy payload.
        }
      }
      await _prefs.setInt(_kSchemaVersion, 1);
    }
  }

  Map<String, TrackedApp> loadTrackedApps() {
    final list = _decodeList(_kTrackedApps);
    final result = <String, TrackedApp>{};
    for (final item in list) {
      final app = TrackedApp.fromJson(item);
      if (app.packageName.isNotEmpty) {
        result[app.packageName] = app;
      }
    }
    return result;
  }

  Future<void> saveTrackedApps(Map<String, TrackedApp> apps) async {
    final encoded = apps.values.map((a) => a.toJson()).toList();
    await _prefs.setString(_kTrackedApps, jsonEncode(encoded));

    // Keep legacy `theta_rules` synchronized for Android native UsageMonitorService.
    final rules = apps.values
        .where((a) => a.rule != null)
        .map((a) => a.rule!.toJson(name: a.displayName, packageName: a.packageName))
        .toList();
    await _prefs.setString(_kLegacyRules, jsonEncode(rules));
  }

  List<UsageDaily> loadUsageDaily() =>
      _decodeList(_kUsageDaily).map(UsageDaily.fromJson).toList();

  Future<void> saveUsageDaily(List<UsageDaily> records) async {
    // Keep at most 60 days of daily aggregates to bound local storage size.
    final sorted = List<UsageDaily>.from(records)
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    final trimmed = sorted.take(1500).map((e) => e.toJson()).toList();
    await _prefs.setString(_kUsageDaily, jsonEncode(trimmed));
  }

  List<LearningGoal> loadGoals() =>
      _decodeList(_kGoals).map(LearningGoal.fromJson).toList();

  Future<void> saveGoals(List<LearningGoal> goals) async {
    await _prefs.setString(
      _kGoals,
      jsonEncode(goals.map((g) => g.toJson()).toList()),
    );
  }

  List<LearningSession> loadSessions() =>
      _decodeList(_kSessions).map(LearningSession.fromJson).toList();

  Future<void> saveSessions(List<LearningSession> sessions) async {
    await _prefs.setString(
      _kSessions,
      jsonEncode(sessions.map((s) => s.toJson()).toList()),
    );
  }

  ActiveSessionDraft? loadActiveDraft() {
    final raw = _prefs.getString(_kActiveDraft);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ActiveSessionDraft.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveActiveDraft(ActiveSessionDraft? draft) async {
    if (draft == null) {
      await _prefs.remove(_kActiveDraft);
    } else {
      await _prefs.setString(_kActiveDraft, jsonEncode(draft.toJson()));
    }
  }

  Map<String, DailyProgress> loadDailyProgress() {
    final list = _decodeList(_kDailyProgress);
    final result = <String, DailyProgress>{};
    for (final item in list) {
      final p = DailyProgress.fromJson(item);
      if (p.dateKey.isNotEmpty) {
        result[p.dateKey] = p;
      }
    }
    return result;
  }

  Future<void> saveDailyProgress(Map<String, DailyProgress> progress) async {
    await _prefs.setString(
      _kDailyProgress,
      jsonEncode(progress.values.map((e) => e.toJson()).toList()),
    );
  }

  List<RewardTransaction> loadLedger() =>
      _decodeList(_kLedger).map(RewardTransaction.fromJson).toList();

  Future<void> saveLedger(List<RewardTransaction> ledger) async {
    await _prefs.setString(
      _kLedger,
      jsonEncode(ledger.map((e) => e.toJson()).toList()),
    );
  }

  Map<String, AchievementState> loadAchievements() {
    final list = _decodeList(_kAchievements);
    final result = <String, AchievementState>{};
    for (final item in list) {
      final state = AchievementState.fromJson(item);
      if (state.id.isNotEmpty) {
        result[state.id] = state;
      }
    }
    return result;
  }

  Future<void> saveAchievements(Map<String, AchievementState> states) async {
    await _prefs.setString(
      _kAchievements,
      jsonEncode(states.values.map((e) => e.toJson()).toList()),
    );
  }

  List<ChatMessage> loadChatHistory() =>
      _decodeList(_kChatHistory).map(ChatMessage.fromJson).toList();

  Future<void> saveChatHistory(List<ChatMessage> messages) async {
    await _prefs.setString(
      _kChatHistory,
      jsonEncode(messages.map((m) => m.toJson()).toList()),
    );
  }

  UserSettings loadSettings() {
    final raw = _prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return const UserSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserSettings.fromJson(decoded);
      }
    } catch (_) {}
    return const UserSettings();
  }

  Future<void> saveSettings(UserSettings settings) async {
    await _prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  StreakWallet? loadStreakWallet() {
    final raw = _prefs.getString(_kStreakWallet);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return StreakWallet.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveStreakWallet(StreakWallet wallet) async {
    await _prefs.setString(_kStreakWallet, jsonEncode(wallet.toJson()));
  }

  Future<void> clearAllData() async {
    await _prefs.remove(_kTrackedApps);
    await _prefs.remove(_kLegacyRules);
    await _prefs.remove(_kUsageDaily);
    await _prefs.remove(_kGoals);
    await _prefs.remove(_kSessions);
    await _prefs.remove(_kActiveDraft);
    await _prefs.remove(_kDailyProgress);
    await _prefs.remove(_kLedger);
    await _prefs.remove(_kStreakWallet);
    await _prefs.remove(_kAchievements);
    await _prefs.remove(_kChatHistory);
    await _prefs.remove(_kSettings);
  }

  List<Map<String, dynamic>> _decodeList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return const [];
  }
}
