import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local_store.dart';
import '../domain/analytics_engine.dart';
import '../domain/date_utils.dart';
import '../domain/focus_coach_engine.dart';
import '../domain/goal_planner.dart';
import '../domain/rewards_domain.dart';
import '../models/achievement.dart';
import '../models/chat_message.dart';
import '../models/daily_progress.dart';
import '../models/installed_app.dart';
import '../models/learning_goal.dart';
import '../models/learning_session.dart';
import '../models/reward_ledger.dart';
import '../models/tracked_app.dart';
import '../models/usage_daily.dart';
import '../services/app_service.dart';
import '../services/notification_service.dart';
import '../services/platform_bridge.dart';
import '../services/usage_monitor_service.dart';

/// Coordinates app discovery, usage ingestion, goals, focus timer, streak,
/// rewards, achievements, and coach state across all supported platforms.
class ThetaController extends ChangeNotifier {
  ThetaController({
    LocalStore? store,
    AppService? appService,
    UsageMonitorService? monitorService,
    NotificationService? notificationService,
  })  : _store = store,
        _appService = appService ?? AppService(),
        _monitor = monitorService ?? UsageMonitorService.instance,
        _notifications = notificationService ?? NotificationService.instance;

  LocalStore? _store;
  final AppService _appService;
  final UsageMonitorService _monitor;
  final NotificationService _notifications;

  final _analyticsEngine = const AnalyticsEngine();
  final _goalPlanner = const GoalPlanner();
  final _rewardsDomain = const RewardsDomain();
  final _coachEngine = FocusCoachEngine();

  bool _loading = true;
  bool _refreshing = false;
  bool _saving = false;
  bool _coachBusy = false;
  bool _usageGranted = false;
  bool _notificationsGranted = false;
  String? _lastError;

  PlatformCapabilities _capabilities =
      PlatformCapabilities.fallbackForCurrentTarget();
  List<InstalledApp> _installedApps = [];
  Map<String, TrackedApp> _trackedApps = {};
  List<UsageDaily> _usageRecords = [];
  List<LearningGoal> _goals = [];
  List<LearningSession> _sessions = [];
  ActiveSessionDraft? _activeDraft;
  Map<String, DailyProgress> _dailyProgress = {};
  List<RewardTransaction> _ledger = [];
  StreakWallet _streakWallet = const StreakWallet(monthKey: '');
  Map<String, AchievementState> _achievements = {};
  List<ChatMessage> _chatHistory = [];
  UserSettings _settings = const UserSettings();

  Timer? _focusTicker;
  Timer? _desktopMonitorTicker;
  final Map<String, int> _desktopPendingSeconds = {};
  final Map<String, DateTime> _desktopLastAlert = {};
  String? _desktopLastPkg;
  String? _desktopLastDateKey;
  int _lastBreakNotifiedMinute = 0;

  bool get loading => _loading;
  bool get saving => _saving;
  bool get coachBusy => _coachBusy;
  bool get usageGranted => _usageGranted;
  bool get notificationsGranted => _notificationsGranted;
  String? get lastError => _lastError;
  PlatformCapabilities get capabilities => _capabilities;

  List<InstalledApp> get installedApps => _installedApps;
  Map<String, TrackedApp> get trackedApps => _trackedApps;
  List<UsageDaily> get usageRecords => _usageRecords;
  List<LearningGoal> get goals => _goals;
  List<LearningGoal> get activeGoals =>
      _goals.where((g) => g.status == GoalStatus.active).toList();
  List<LearningSession> get sessions => _sessions;
  ActiveSessionDraft? get activeDraft => _activeDraft;
  Map<String, DailyProgress> get dailyProgress => _dailyProgress;
  List<RewardTransaction> get ledger => _ledger;
  StreakWallet get streakWallet => _streakWallet;
  Map<String, AchievementState> get achievements => _achievements;
  List<ChatMessage> get chatHistory => _chatHistory;
  UserSettings get settings => _settings;
  GoalPlanner get goalPlanner => _goalPlanner;
  bool get hasByokKey => _coachEngine.resolveByokKey(_settings).isNotEmpty;
  bool get isBackgroundMonitorActive =>
      _capabilities.isAndroid &&
      _usageGranted &&
      _settings.backgroundMonitorEnabled;

  DateTime get _now => DateTime.now();
  String get todayKey => ThetaDateUtils.toDateKey(_now);

  int get pointBalance => RewardsDomain.balanceFromLedger(_ledger);

  int get earnedPointsToday =>
      RewardsDomain.earnedTodayFromRoutine(_ledger, todayKey);

  DailyProgress get todayProgress =>
      _dailyProgress[todayKey] ??
      DailyProgress(
        dateKey: todayKey,
        studyMinutes: 0,
        minTargetMinutes: _settings.dailyStreakMinMinutes,
        goalMet: false,
      );

  /// Total study seconds today including any active focus session timer.
  int get todayStudyTotalSeconds {
    final recorded = todayProgress.studyMinutes * 60;
    final live = _activeDraft?.elapsedSecondsAt(_now) ?? 0;
    return recorded + live;
  }

  /// Active goals scheduled for today & count completed today.
  ({int completed, int total}) get todayTaskCounts {
    final today = _now;
    final scheduledToday =
        _goals.where((g) => g.isScheduledFor(today)).toList();
    if (scheduledToday.isEmpty) {
      return (completed: 0, total: 0);
    }
    final completedIds = todayProgress.completedGoalIds.toSet();
    final done = scheduledToday.where((g) => completedIds.contains(g.id)).length;
    return (completed: done, total: scheduledToday.length);
  }

  AnalyticsReport get analytics => _analyticsEngine.buildReport(
        now: _now,
        usageRecords: _usageRecords,
        trackedApps: _trackedApps,
        dailyProgress: _dailyProgress,
        sessions: _sessions,
      );

  StreakSummary get streak => _rewardsDomain.summarizeStreak(
        progressMap: _dailyProgress,
        now: _now,
      );

  GoalProposal buildAutoGoalProposal([double? ratio]) {
    final report = analytics;
    return _goalPlanner.proposeFromBaseline(
      baselineEntertainmentMinutes: report.sevenDayBaselineMinutes,
      conversionRatio: ratio ?? _settings.defaultConversionRatio,
      activeDaysCount: report.activeTrackedDaysCount,
    );
  }

  Future<void> initialize() async {
    _loading = true;
    _lastError = null;
    notifyListeners();

    try {
      _store ??= await LocalStore.open();
      _capabilities = await PlatformBridge.getCapabilities();

      _trackedApps = _store!.loadTrackedApps();
      _usageRecords = _store!.loadUsageDaily();
      _goals = _store!.loadGoals();
      _sessions = _store!.loadSessions();
      _activeDraft = _store!.loadActiveDraft();
      _dailyProgress = _store!.loadDailyProgress();
      _ledger = _store!.loadLedger();
      _streakWallet =
          _rewardsDomain.syncMonthlyGift(_store!.loadStreakWallet(), _now);
      _achievements = _store!.loadAchievements();
      _chatHistory = _store!.loadChatHistory();
      _settings = _store!.loadSettings();

      await _applyAutoStreakRecovery();
      await refreshPlatformState(reloadApps: true);
      _syncFocusTicker();
      _syncDesktopMonitor();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshPlatformState({bool reloadApps = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final shouldFetchApps =
          reloadApps || _installedApps.isEmpty;

      final appsFuture = shouldFetchApps
          ? _appService.getLaunchableApps().timeout(
                const Duration(seconds: 6),
                onTimeout: () => _installedApps,
              )
          : Future<List<InstalledApp>>.value(_installedApps);

      final results = await Future.wait([
        appsFuture,
        _monitor.hasUsageAccess().timeout(
              const Duration(seconds: 3),
              onTimeout: () => _usageGranted,
            ),
        _notifications.hasPermission().timeout(
              const Duration(seconds: 3),
              onTimeout: () => _notificationsGranted,
            ),
      ]);
      final nativeApps = results[0] as List<InstalledApp>;
      _usageGranted = results[1] as bool;
      _notificationsGranted = results[2] as bool;

      if (nativeApps.isNotEmpty) {
        _installedApps = nativeApps;
      } else {
        _installedApps = _mergePresetAndCustomApps();
      }

      if (_capabilities.isAndroid && _usageGranted) {
        await refreshNativeUsage().timeout(
          const Duration(seconds: 6),
          onTimeout: () {},
        );
        await _syncNativeMonitor();
      }
      await _reconcileTrackedRules();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  List<InstalledApp> _mergePresetAndCustomApps() {
    final map = <String, InstalledApp>{
      for (final p in AppService.entertainmentPresets) p.packageName: p,
    };
    for (final tracked in _trackedApps.values) {
      map.putIfAbsent(
        tracked.packageName,
        () => InstalledApp(
          name: tracked.displayName,
          packageName: tracked.packageName,
        ),
      );
    }
    final list = map.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<void> refreshNativeUsage() async {
    final nativeRows = await _monitor.queryNativeDailyUsage(days: 7);
    if (nativeRows.isEmpty) return;

    final byKey = <String, UsageDaily>{
      for (final row in _usageRecords) '${row.dateKey}|${row.packageName}': row,
    };
    for (final row in nativeRows) {
      final key = '${row.dateKey}|${row.packageName}';
      byKey[key] = row;
    }
    _usageRecords = byKey.values.toList();
    await _store?.saveUsageDaily(_usageRecords);
    _evaluateAchievements();
  }

  Future<void> refreshPermissionsOnResume() async {
    final prevUsage = _usageGranted;
    final usage = await _monitor.hasUsageAccess();
    final notif = await _notifications.hasPermission();
    if (usage != prevUsage || notif != _notificationsGranted) {
      _usageGranted = usage;
      _notificationsGranted = notif;
      if (_usageGranted && _capabilities.isAndroid) {
        await refreshNativeUsage();
        await _syncNativeMonitor();
      }
      notifyListeners();
    }
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await _notifications.requestPermission();
    _notificationsGranted = granted;
    notifyListeners();
    return granted;
  }

  Future<void> openUsageAccessSettings() async {
    await _monitor.openUsageAccessSettings();
  }

  Future<void> openAppDetailsSettings() async {
    await _monitor.openAppDetailsSettings();
  }

  Future<void> _reconcileTrackedRules() async {
    if (!_capabilities.isAndroid || _installedApps.isEmpty) return;
    // Update display names if app name changed on device; keep custom rules untouched.
    final byPkg = {for (final a in _installedApps) a.packageName: a};
    var changed = false;
    final updated = <String, TrackedApp>{};
    for (final entry in _trackedApps.entries) {
      final installed = byPkg[entry.key];
      if (installed != null && installed.name != entry.value.displayName) {
        updated[entry.key] = entry.value.copyWith(displayName: installed.name);
        changed = true;
      } else {
        updated[entry.key] = entry.value;
      }
    }
    if (changed) {
      _trackedApps = updated;
      await _store?.saveTrackedApps(_trackedApps);
    }
  }

  Future<void> saveAppConfiguration({
    required InstalledApp app,
    required AppCategory category,
    required bool isTracked,
    AppLimitRule? rule,
    bool isCustom = false,
  }) async {
    _saving = true;
    notifyListeners();
    try {
      _trackedApps[app.packageName] = TrackedApp(
        packageName: app.packageName,
        displayName: app.name,
        category: category,
        isTracked: isTracked,
        isCustom: isCustom || (_trackedApps[app.packageName]?.isCustom ?? false),
        rule: rule,
      );
      if (!_installedApps.any((a) => a.packageName == app.packageName)) {
        _installedApps = [..._installedApps, app]
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      }
      await _store?.saveTrackedApps(_trackedApps);
      await _syncNativeMonitor();
      await _syncReminderForApp(app.name, app.packageName, rule);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<void> removeAppRule(String packageName) async {
    final existing = _trackedApps[packageName];
    if (existing == null) return;
    _saving = true;
    notifyListeners();
    try {
      _trackedApps[packageName] = existing.copyWith(clearRule: true);
      await _store?.saveTrackedApps(_trackedApps);
      await _notifications.cancelReminder(packageName);
      await _syncNativeMonitor();
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<void> toggleAppTracked(InstalledApp app, bool isTracked) async {
    final existing = _trackedApps[app.packageName];
    if (existing != null) {
      _trackedApps[app.packageName] = existing.copyWith(isTracked: isTracked);
    } else {
      _trackedApps[app.packageName] = TrackedApp(
        packageName: app.packageName,
        displayName: app.name,
        category: AppCategory.suggestFor(name: app.name, packageName: app.packageName),
        isTracked: isTracked,
      );
    }
    await _store?.saveTrackedApps(_trackedApps);
    notifyListeners();
  }

  Future<void> addCustomTrackedApp({
    required String name,
    required AppCategory category,
  }) async {
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final pkg = 'custom.$slug.${DateTime.now().millisecondsSinceEpoch}';
    final app = InstalledApp(name: name.trim(), packageName: pkg);
    await saveAppConfiguration(
      app: app,
      category: category,
      isTracked: true,
      isCustom: true,
    );
  }

  /// Logs entertainment usage minutes manually (for iOS/Desktop or quick check-in).
  Future<void> logEntertainmentUsage({
    required InstalledApp app,
    required int minutes,
    AppCategory? category,
    DateTime? at,
  }) async {
    if (minutes <= 0) return;
    final timestamp = at ?? _now;
    final dateKey = ThetaDateUtils.toDateKey(timestamp);
    final hour = timestamp.hour.coerceIn(0, 23);

    if (!_trackedApps.containsKey(app.packageName)) {
      _trackedApps[app.packageName] = TrackedApp(
        packageName: app.packageName,
        displayName: app.name,
        category: category ??
            AppCategory.suggestFor(name: app.name, packageName: app.packageName),
        isTracked: true,
      );
      await _store?.saveTrackedApps(_trackedApps);
    }

    _incrementUsageRecord(
      dateKey: dateKey,
      packageName: app.packageName,
      addMinutes: minutes,
      hour: hour,
      addOpens: 1,
    );
    await _store?.saveUsageDaily(_usageRecords);
    _evaluateAchievements();
    notifyListeners();
  }

  void _incrementUsageRecord({
    required String dateKey,
    required String packageName,
    required int addMinutes,
    required int hour,
    required int addOpens,
  }) {
    final idx = _usageRecords.indexWhere(
      (r) => r.dateKey == dateKey && r.packageName == packageName,
    );
    if (idx >= 0) {
      final current = _usageRecords[idx];
      final hours = List<int>.from(current.hourlyMinutes);
      hours[hour] += addMinutes;
      _usageRecords[idx] = current.copyWith(
        totalMinutes: current.totalMinutes + addMinutes,
        hourlyMinutes: hours,
        openCount: current.openCount + addOpens,
      );
    } else {
      final hours = List<int>.filled(24, 0);
      hours[hour] = addMinutes;
      _usageRecords.add(
        UsageDaily(
          dateKey: dateKey,
          packageName: packageName,
          totalMinutes: addMinutes,
          hourlyMinutes: hours,
          openCount: addOpens,
        ),
      );
    }
  }

  Future<void> _syncNativeMonitor() async {
    if (!_capabilities.isAndroid) return;
    final rules = _trackedApps.values
        .where((a) => a.rule != null)
        .map((a) => a.rule!.toJson(name: a.displayName, packageName: a.packageName))
        .toList();
    if (!_settings.backgroundMonitorEnabled || !_usageGranted) {
      await _monitor.stop();
    } else {
      await _monitor.saveAndStart(rules);
    }
  }

  Future<void> _syncReminderForApp(
    String appName,
    String packageName,
    AppLimitRule? rule,
  ) async {
    await _notifications.cancelReminder(packageName);
    if (rule == null) return;
    // On platforms without an OS foreground service (iOS, macOS, Windows),
    // Mode 1 ("Đến giờ") schedules a helpful local reminder for that cutoff time.
    if (!_capabilities.isAndroid && rule.mode == AppRuleMode.untilTime) {
      final parts = rule.value.split(':');
      final hh = int.tryParse(parts.first) ?? 22;
      final mm = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
      final now = _now;
      var target = DateTime(now.year, now.month, now.day, hh, mm);
      if (!target.isAfter(now)) {
        target = target.add(const Duration(days: 1));
      }
      await _notifications.scheduleAppReminder(
        appName: appName,
        packageName: packageName,
        at: target,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Learning Goals
  // ---------------------------------------------------------------------------

  Future<void> saveGoal(LearningGoal goal) async {
    final idx = _goals.indexWhere((g) => g.id == goal.id);
    if (idx >= 0) {
      _goals[idx] = goal;
    } else {
      _goals = [goal, ..._goals];
    }
    await _store?.saveGoals(_goals);
    await _syncGoalReminder(goal);
    _evaluateAchievements();
    notifyListeners();
  }

  Future<void> deleteGoal(String goalId) async {
    _goals = _goals.where((g) => g.id != goalId).toList();
    await _store?.saveGoals(_goals);
    await _notifications.cancelId('goal_$goalId'.hashCode);
    notifyListeners();
  }

  Future<void> resetGoalSteps(LearningGoal goal) async {
    final resetSteps =
        goal.steps.map((s) => s.copyWith(completed: false)).toList();
    final resetSubs =
        goal.subTasks.map((t) => t.copyWith(completed: false)).toList();
    await saveGoal(goal.copyWith(steps: resetSteps, subTasks: resetSubs));
  }

  /// Extracts 10% of today's entertainment duration; requires >= 10 minutes.
  Future<LearningGoal?> createQuickGoalFromEntertainment() async {
    final report = analytics;
    final extracted = (report.todayEntertainmentMinutes * 0.10).round();
    if (extracted < 10) return null;

    final now = _now;
    final target = extracted.clamp(10, 180);
    final goal = LearningGoal(
      id: 'quick_${now.microsecondsSinceEpoch}',
      title: 'Học nhanh $target phút',
      subject: 'Tập trung',
      targetMinutes: target,
      scheduleDays: const [1, 2, 3, 4, 5, 6, 7],
      source: GoalSource.autoSuggested,
      status: GoalStatus.active,
      createdAt: now,
      preferredTime:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      ratioPattern: '4/2/4',
      steps: _goalPlanner.generateRatioPlan(
        topic: 'Học nhanh $target phút',
        subject: 'Tập trung',
        totalMinutes: target,
        ratioParts: const [4, 2, 4],
        startHour: now.hour,
        startMinute: now.minute,
        idPrefix: 'quick_${now.millisecondsSinceEpoch}',
      ),
    );
    await saveGoal(goal);
    return goal;
  }

  Future<void> toggleGoalSubTask(LearningGoal goal, String subTaskId) async {
    final updatedSubs = goal.subTasks
        .map((t) => t.id == subTaskId ? t.copyWith(completed: !t.completed) : t)
        .toList();
    final updatedGoal = goal.copyWith(subTasks: updatedSubs);
    await saveGoal(updatedGoal);

    final allSubsDone =
        updatedSubs.isNotEmpty && updatedSubs.every((t) => t.completed);
    final allStepsDone = updatedGoal.totalStudyStepsCount == 0 ||
        updatedGoal.completedStudyStepsCount >= updatedGoal.totalStudyStepsCount;
    if (allSubsDone &&
        allStepsDone &&
        !todayProgress.completedGoalIds.contains(goal.id)) {
      await markGoalCompletedToday(updatedGoal);
    }
  }

  Future<void> _syncGoalReminder(LearningGoal goal) async {
    final notifId = 'goal_${goal.id}'.hashCode;
    await _notifications.cancelId(notifId);
    if (goal.status != GoalStatus.active || goal.preferredTime == null) return;
    final parts = goal.preferredTime!.split(':');
    if (parts.length < 2) return;
    final hh = int.tryParse(parts[0]);
    final mm = int.tryParse(parts[1]);
    if (hh == null || mm == null) return;
    final now = _now;
    var at = DateTime(now.year, now.month, now.day, hh, mm);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _notifications.scheduleReminder(
      id: notifId,
      title: 'Đến giờ học · ${goal.title}',
      body: 'Mục tiêu hôm nay: ${goal.targetMinutes} phút (${goal.subject}).',
      at: at,
    );
  }

  /// Marks a goal completed for today based on user confirmation (and awards bonus).
  Future<int> markGoalCompletedToday(LearningGoal goal) async {
    final now = _now;
    final key = ThetaDateUtils.toDateKey(now);
    final existing = _dailyProgress[key] ??
        DailyProgress(
          dateKey: key,
          studyMinutes: 0,
          minTargetMinutes: _settings.dailyStreakMinMinutes,
          goalMet: false,
        );

    final completedIds = List<String>.from(existing.completedGoalIds);
    if (!completedIds.contains(goal.id)) {
      completedIds.add(goal.id);
    }

    // If user confirms goal completion without running timer, credit at least 0 extra
    // minutes unless today's minutes were 0, or keep goalMet check accurate.
    final updatedMinutes = existing.studyMinutes < goal.targetMinutes
        ? existing.studyMinutes + goal.targetMinutes
        : existing.studyMinutes;

    final updatedProgress = existing.copyWith(
      studyMinutes: updatedMinutes,
      goalMet: existing.goalMet || completedIds.isNotEmpty,
      completedGoalIds: completedIds,
    );
    _dailyProgress[key] = updatedProgress;

    final rewardRes = _rewardsDomain.awardRoutinePoints(
      ledger: _ledger,
      transactionId: 'daily_goal_${key}_${goal.id}',
      dateKey: key,
      type: RewardTransactionType.earnGoal,
      requestedPoints: RewardsDomain.dailyGoalBonusPoints,
      reason: 'Hoàn thành mục tiêu "${goal.title}"',
      now: now,
    );
    _ledger = rewardRes.ledger;

    final streakSnapshot = streak.currentStreak;
    _dailyProgress[key] = _dailyProgress[key]!.copyWith(
      streakSnapshot: streakSnapshot,
    );

    _evaluateAchievements();
    await _persistStudyAndRewards();
    notifyListeners();
    return rewardRes.awardedPoints;
  }

  /// Completes a 5-minute micro-task step (Stage 4 instant reward & Stage 5 summary).
  Future<({
    int pointsAwarded,
    int completedSteps,
    int totalSteps,
    bool allStudyStepsDone,
    int totalStudyMinutes,
    int totalBreakMinutes,
    int totalPlanPoints,
  })> completeGoalStep(LearningGoal goal, LearningStep step) async {
    if (step.completed) {
      final studyDone = goal.steps.where((s) => !s.isBreak && s.completed).length;
      final studyTotal = goal.steps.where((s) => !s.isBreak).length;
      return (
        pointsAwarded: 0,
        completedSteps: goal.completedAllStepsCount,
        totalSteps: goal.steps.length,
        allStudyStepsDone: studyTotal > 0 && studyDone >= studyTotal,
        totalStudyMinutes: goal.steps
            .where((s) => !s.isBreak && s.completed)
            .fold<int>(0, (sum, s) => sum + s.durationMinutes),
        totalBreakMinutes: goal.steps
            .where((s) => s.isBreak && s.completed)
            .fold<int>(0, (sum, s) => sum + s.durationMinutes),
        totalPlanPoints: goal.steps
            .where((s) => !s.isBreak && s.completed)
            .fold<int>(0, (sum, s) => sum + s.points),
      );
    }

    final now = _now;
    final key = ThetaDateUtils.toDateKey(now);
    final updatedSteps = goal.steps
        .map((s) => s.id == step.id ? s.copyWith(completed: true) : s)
        .toList();
    final updatedGoal = goal.copyWith(steps: updatedSteps);
    final idx = _goals.indexWhere((g) => g.id == goal.id);
    if (idx >= 0) {
      _goals[idx] = updatedGoal;
    }

    var awarded = 0;
    final prev = _dailyProgress[key] ??
        DailyProgress(
          dateKey: key,
          studyMinutes: 0,
          minTargetMinutes: _settings.dailyStreakMinMinutes,
          goalMet: false,
        );

    var updatedStudyMinutes = prev.studyMinutes;
    final completedIds = List<String>.from(prev.completedGoalIds);

    if (!step.isBreak) {
      updatedStudyMinutes += step.durationMinutes;
      final session = LearningSession(
        id: 'step_${goal.id}_${step.id}_$key',
        goalId: goal.id,
        title: '${goal.title}: ${step.title}',
        startedAt: now.subtract(Duration(minutes: step.durationMinutes)),
        endedAt: now,
        validMinutes: step.durationMinutes,
        status: SessionStatus.completed,
        dateKey: key,
      );
      if (!_sessions.any((s) => s.id == session.id)) {
        _sessions = [session, ..._sessions];
      }

      final rewardRes = _rewardsDomain.awardRoutinePoints(
        ledger: _ledger,
        transactionId: 'step_${key}_${goal.id}_${step.id}',
        dateKey: key,
        type: RewardTransactionType.earnSession,
        requestedPoints: step.points,
        reason: 'Chặng ${step.index}: ${step.title}',
        now: now,
      );
      _ledger = rewardRes.ledger;
      awarded += rewardRes.awardedPoints;
    }

    final studyTotal = updatedSteps.where((s) => !s.isBreak).length;
    final studyDone = updatedSteps.where((s) => !s.isBreak && s.completed).length;
    final allStudyDone = studyTotal > 0 && studyDone >= studyTotal;

    if (allStudyDone && !completedIds.contains(goal.id)) {
      completedIds.add(goal.id);
    }

    _dailyProgress[key] = prev.copyWith(
      studyMinutes: updatedStudyMinutes,
      goalMet: prev.goalMet || completedIds.isNotEmpty,
      completedGoalIds: completedIds,
    );
    _dailyProgress[key] = _dailyProgress[key]!.copyWith(
      streakSnapshot: streak.currentStreak,
    );

    _evaluateAchievements();
    await _store?.saveGoals(_goals);
    await _persistStudyAndRewards();
    notifyListeners();

    return (
      pointsAwarded: awarded,
      completedSteps: updatedGoal.completedAllStepsCount,
      totalSteps: updatedSteps.length,
      allStudyStepsDone: allStudyDone,
      totalStudyMinutes: updatedSteps
          .where((s) => !s.isBreak && s.completed)
          .fold<int>(0, (sum, s) => sum + s.durationMinutes),
      totalBreakMinutes: updatedSteps
          .where((s) => s.isBreak && s.completed)
          .fold<int>(0, (sum, s) => sum + s.durationMinutes),
      totalPlanPoints: updatedSteps
          .where((s) => !s.isBreak && s.completed)
          .fold<int>(0, (sum, s) => sum + s.points),
    );
  }

  // ---------------------------------------------------------------------------
  // Focus / Learning Session Timer
  // ---------------------------------------------------------------------------

  Future<void> startFocusSession({
    LearningGoal? goal,
    String? customTitle,
    int targetMinutes = 25,
    bool countdownMode = true,
    int breakIntervalMinutes = 25,
  }) async {
    final now = _now;
    final draft = ActiveSessionDraft(
      sessionId: 'sess_${now.microsecondsSinceEpoch}',
      goalId: goal?.id,
      title: goal?.title ?? (customTitle?.trim().isNotEmpty == true ? customTitle!.trim() : 'Phiên tập trung'),
      startedAt: now,
      lastResumedAt: now,
      accumulatedSeconds: 0,
      isPaused: false,
      countdownMode: countdownMode,
      targetMinutes: targetMinutes.clamp(1, 240),
      breakIntervalMinutes: breakIntervalMinutes.clamp(5, 120),
    );
    _activeDraft = draft;
    _lastBreakNotifiedMinute = 0;
    await _store?.saveActiveDraft(_activeDraft);

    if (countdownMode) {
      await _notifications.scheduleReminder(
        id: 90010,
        title: 'Hoàn thành phiên tập trung!',
        body: 'Bạn đã hoàn thành ${draft.targetMinutes} phút cho "${draft.title}".',
        at: now.add(Duration(minutes: draft.targetMinutes)),
      );
    }

    _syncFocusTicker();
    notifyListeners();
  }

  Future<void> togglePauseFocusSession() async {
    final draft = _activeDraft;
    if (draft == null) return;
    final now = _now;
    if (draft.isPaused) {
      _activeDraft = draft.copyWith(
        isPaused: false,
        lastResumedAt: now,
      );
    } else {
      _activeDraft = draft.copyWith(
        isPaused: true,
        accumulatedSeconds: draft.elapsedSecondsAt(now),
      );
      await _notifications.cancelId(90010);
    }
    await _store?.saveActiveDraft(_activeDraft);
    _syncFocusTicker();
    notifyListeners();
  }

  Future<({LearningSession? session, int pointsAwarded, List<AchievementDefinition> unlocked})>
      completeFocusSession() async {
    final draft = _activeDraft;
    if (draft == null) {
      return (session: null, pointsAwarded: 0, unlocked: <AchievementDefinition>[]);
    }

    final now = _now;
    final elapsedSec = draft.elapsedSecondsAt(now);
    final validMinutes = (elapsedSec / 60).round().clamp(
          elapsedSec >= 30 ? 1 : 0,
          480,
        );

    await _notifications.cancelId(90010);
    _activeDraft = null;
    await _store?.saveActiveDraft(null);
    _syncFocusTicker();

    if (validMinutes <= 0) {
      notifyListeners();
      return (session: null, pointsAwarded: 0, unlocked: <AchievementDefinition>[]);
    }

    final dateKey = ThetaDateUtils.toDateKey(now);
    final session = LearningSession(
      id: draft.sessionId,
      goalId: draft.goalId,
      title: draft.title,
      startedAt: draft.startedAt,
      endedAt: now,
      validMinutes: validMinutes,
      status: !draft.countdownMode || validMinutes >= draft.targetMinutes
          ? SessionStatus.completed
          : SessionStatus.interrupted,
      dateKey: dateKey,
    );

    _sessions = [session, ..._sessions];

    final prev = _dailyProgress[dateKey] ??
        DailyProgress(
          dateKey: dateKey,
          studyMinutes: 0,
          minTargetMinutes: _settings.dailyStreakMinMinutes,
          goalMet: false,
        );
    final totalStudyToday = prev.studyMinutes + validMinutes;
    final completedIds = List<String>.from(prev.completedGoalIds);

    var bonusPoints = 0;
    final sessionPts = _rewardsDomain.awardRoutinePoints(
      ledger: _ledger,
      transactionId: 'session_${session.id}',
      dateKey: dateKey,
      type: RewardTransactionType.earnSession,
      requestedPoints: validMinutes * RewardsDomain.pointsPerStudyMinute,
      reason: 'Học $validMinutes phút · ${session.title}',
      now: now,
    );
    _ledger = sessionPts.ledger;
    bonusPoints += sessionPts.awardedPoints;

    if (draft.goalId != null) {
      final matchingGoal = _goals.where((g) => g.id == draft.goalId).firstOrNull;
      final goalMinutesToday = _sessions
          .where((s) => s.dateKey == dateKey && s.goalId == draft.goalId)
          .fold<int>(0, (sum, s) => sum + s.validMinutes);
      if (matchingGoal != null &&
          goalMinutesToday >= matchingGoal.targetMinutes &&
          !completedIds.contains(matchingGoal.id)) {
        completedIds.add(matchingGoal.id);
        final goalPts = _rewardsDomain.awardRoutinePoints(
          ledger: _ledger,
          transactionId: 'daily_goal_${dateKey}_${matchingGoal.id}',
          dateKey: dateKey,
          type: RewardTransactionType.earnGoal,
          requestedPoints: RewardsDomain.dailyGoalBonusPoints,
          reason: 'Hoàn thành mục tiêu "${matchingGoal.title}"',
          now: now,
        );
        _ledger = goalPts.ledger;
        bonusPoints += goalPts.awardedPoints;
      }
    }

    _dailyProgress[dateKey] = prev.copyWith(
      studyMinutes: totalStudyToday,
      goalMet: prev.goalMet || completedIds.isNotEmpty,
      completedGoalIds: completedIds,
    );
    final updatedStreak = streak.currentStreak;
    _dailyProgress[dateKey] = _dailyProgress[dateKey]!.copyWith(
      streakSnapshot: updatedStreak,
    );

    final unlocked = _evaluateAchievements();
    await _persistStudyAndRewards();
    notifyListeners();
    return (session: session, pointsAwarded: bonusPoints, unlocked: unlocked);
  }

  Future<void> cancelFocusSession() async {
    _activeDraft = null;
    await _notifications.cancelId(90010);
    await _store?.saveActiveDraft(null);
    _syncFocusTicker();
    notifyListeners();
  }

  void _syncFocusTicker() {
    _focusTicker?.cancel();
    _focusTicker = null;
    final draft = _activeDraft;
    if (draft == null || draft.isPaused) return;

    _focusTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = _activeDraft;
      if (current == null || current.isPaused) {
        _focusTicker?.cancel();
        return;
      }
      if (_settings.breakRemindersEnabled && current.breakIntervalMinutes > 0) {
        final elapsedMin = current.elapsedSecondsAt(_now) ~/ 60;
        if (elapsedMin > 0 &&
            elapsedMin % current.breakIntervalMinutes == 0 &&
            elapsedMin != _lastBreakNotifiedMinute) {
          _lastBreakNotifiedMinute = elapsedMin;
          _notifications.showAlert(
            id: 90011,
            title: 'Nhắc nghỉ giữa phiên',
            body: 'Bạn đã tập trung $elapsedMin phút. Hãy đứng dậy vươn vai 3–5 phút nhé.',
          );
        }
      }
      notifyListeners();
    });
  }

  // ---------------------------------------------------------------------------
  // Windows Foreground Monitor (while Theta is open on Windows)
  // ---------------------------------------------------------------------------

  void _syncDesktopMonitor() {
    _desktopMonitorTicker?.cancel();
    _desktopMonitorTicker = null;
    if (!_capabilities.isWindows || !_capabilities.supportsForegroundTracking) {
      return;
    }
    _desktopMonitorTicker = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _pollWindowsForeground(),
    );
  }

  Future<void> _pollWindowsForeground() async {
    final fg = await _monitor.getForegroundApp();
    if (fg == null) return;

    final now = _now;
    final key = ThetaDateUtils.toDateKey(now);
    if (_desktopLastDateKey != key) {
      _desktopLastDateKey = key;
      _desktopLastAlert.clear();
      _desktopPendingSeconds.clear();
    }

    final tracked = _trackedApps[fg.packageName];
    final isTrackedApp = tracked != null && tracked.isTracked;

    if (isTrackedApp) {
      final addOpens = _desktopLastPkg != fg.packageName ? 1 : 0;
      _desktopLastPkg = fg.packageName;
      final acc = (_desktopPendingSeconds[fg.packageName] ?? 0) + 5;
      if (acc >= 60) {
        final mins = acc ~/ 60;
        _desktopPendingSeconds[fg.packageName] = acc % 60;
        _incrementUsageRecord(
          dateKey: key,
          packageName: fg.packageName,
          addMinutes: mins,
          hour: now.hour.coerceIn(0, 23),
          addOpens: addOpens,
        );
        await _store?.saveUsageDaily(_usageRecords);
        notifyListeners();
      } else {
        _desktopPendingSeconds[fg.packageName] = acc;
        if (addOpens > 0) {
          _incrementUsageRecord(
            dateKey: key,
            packageName: fg.packageName,
            addMinutes: 0,
            hour: now.hour.coerceIn(0, 23),
            addOpens: 1,
          );
        }
      }

      final rule = tracked.rule;
      if (rule != null) {
        final parts = rule.value.split(':');
        final hh = int.tryParse(parts.first) ?? 22;
        final mm = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
        var reached = false;
        if (rule.mode == AppRuleMode.untilTime) {
          final currentMinutes = now.hour * 60 + now.minute;
          final targetMinutes = hh * 60 + mm;
          reached = currentMinutes >= targetMinutes;
        } else {
          final thresholdMinutes = hh * 60 + mm;
          final usedToday = _usageRecords
              .where((r) => r.dateKey == key && r.packageName == fg.packageName)
              .fold<int>(0, (sum, r) => sum + r.totalMinutes);
          reached = thresholdMinutes > 0 && usedToday >= thresholdMinutes;
        }
        if (reached) {
          final prevAlert = _desktopLastAlert[fg.packageName];
          if (prevAlert == null || now.difference(prevAlert).inSeconds >= 60) {
            _desktopLastAlert[fg.packageName] = now;
            await _notifications.showAlert(
              id: fg.packageName.hashCode,
              title: rule.mode == AppRuleMode.untilTime
                  ? 'Đã đến giờ giới hạn · ${tracked.displayName}'
                  : 'Đã đạt thời lượng · ${tracked.displayName}',
              body:
                  '${tracked.displayName} đang mở và đã chạm mốc ${rule.value}. Hãy cân nhắc nghỉ ngơi hoặc quay lại phiên học.',
            );
          }
        }
      }
    } else {
      _desktopLastPkg = fg.packageName;
    }
  }

  // ---------------------------------------------------------------------------
  // Streak Recovery, Achievements & Persistence
  // ---------------------------------------------------------------------------

  Future<void> _applyAutoStreakRecovery() async {
    final res = _rewardsDomain.recoverWithWallet(
      wallet: _streakWallet,
      ledger: _ledger,
      progressMap: _dailyProgress,
      now: _now,
    );
    _streakWallet = res.wallet;
    if (res.recovered) {
      _ledger = res.ledger;
      _dailyProgress = res.progressMap;
      _evaluateAchievements();
      await _persistStudyAndRewards();
    } else {
      await _store?.saveStreakWallet(_streakWallet);
    }
  }

  Future<({bool success, String message})> buyStreakRecoveryPass() async {
    final res = _rewardsDomain.buyRecoveryPass(
      wallet: _streakWallet,
      ledger: _ledger,
      now: _now,
    );
    _streakWallet = res.wallet;
    if (res.success) {
      _ledger = res.ledger;
      await _persistStudyAndRewards();
      notifyListeners();
    }
    return (success: res.success, message: res.message);
  }

  Future<({bool success, String message})> confirmRecoverStreak() async {
    final walletRes = _rewardsDomain.recoverWithWallet(
      wallet: _streakWallet,
      ledger: _ledger,
      progressMap: _dailyProgress,
      now: _now,
    );
    _streakWallet = walletRes.wallet;
    if (walletRes.recovered) {
      _ledger = walletRes.ledger;
      _dailyProgress = walletRes.progressMap;
      _evaluateAchievements();
      await _persistStudyAndRewards();
      notifyListeners();
      return (
        success: true,
        message: walletRes.message ?? 'Đã khôi phục chuỗi thành công.',
      );
    }
    return (
      success: false,
      message: walletRes.message ?? 'Hiện không có chuỗi nào cần khôi phục.',
    );
  }

  List<AchievementDefinition> _evaluateAchievements() {
    final res = _rewardsDomain.evaluateAchievements(
      currentStates: _achievements,
      ledger: _ledger,
      sessions: _sessions,
      goals: _goals,
      progressMap: _dailyProgress,
      analytics: analytics,
      streak: streak,
      now: _now,
      trackedApps: _trackedApps,
    );
    _achievements = res.states;
    _ledger = res.ledger;
    return res.newlyUnlocked;
  }

  Future<void> _persistStudyAndRewards() async {
    await Future.wait([
      _store?.saveSessions(_sessions) ?? Future.value(),
      _store?.saveDailyProgress(_dailyProgress) ?? Future.value(),
      _store?.saveLedger(_ledger) ?? Future.value(),
      _store?.saveStreakWallet(_streakWallet) ?? Future.value(),
      _store?.saveAchievements(_achievements) ?? Future.value(),
    ]);
  }

  // ---------------------------------------------------------------------------
  // Focus Coach Chat & Settings
  // ---------------------------------------------------------------------------

  Future<void> sendCoachMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _coachBusy) return;

    final userMsg = ChatMessage(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
      isUser: true,
      text: trimmed,
      createdAt: _now,
    );
    _chatHistory = [..._chatHistory, userMsg];
    _coachBusy = true;
    notifyListeners();

    try {
      final priorHistory = List<ChatMessage>.from(
        _chatHistory.take(_chatHistory.length - 1),
      );
      final reply = await _coachEngine.reply(
        userPrompt: trimmed,
        analytics: analytics,
        streak: streak,
        activeGoals: activeGoals,
        settings: _settings,
        now: _now,
        history: priorHistory,
      );
      _chatHistory = [..._chatHistory, reply];
      await _store?.saveChatHistory(_chatHistory);
    } finally {
      _coachBusy = false;
      notifyListeners();
    }
  }

  Future<void> applyCoachSuggestedGoal(ChatMessage message) async {
    final suggestion = message.suggestedGoal;
    if (suggestion == null || suggestion.applied) return;

    final goal = LearningGoal(
      id: 'goal_${DateTime.now().microsecondsSinceEpoch}',
      title: suggestion.title,
      subject: suggestion.subject,
      targetMinutes: suggestion.targetMinutes,
      scheduleDays: const [1, 2, 3, 4, 5, 6, 7],
      source: GoalSource.autoSuggested,
      status: GoalStatus.active,
      createdAt: _now,
      preferredTime: suggestion.preferredTime,
      steps: suggestion.steps,
    );
    await saveGoal(goal);

    _chatHistory = _chatHistory
        .map((m) => m.id == message.id
            ? m.copyWith(suggestedGoal: suggestion.copyWith(applied: true))
            : m)
        .toList();
    await _store?.saveChatHistory(_chatHistory);
    notifyListeners();
  }

  Future<void> clearCoachHistory() async {
    _chatHistory = [];
    await _store?.saveChatHistory(const []);
    notifyListeners();
  }

  Future<void> updateSettings(UserSettings next) async {
    final bgChanged =
        next.backgroundMonitorEnabled != _settings.backgroundMonitorEnabled;
    _settings = next;
    await _store?.saveSettings(next);
    if (bgChanged) {
      await _syncNativeMonitor();
    }
    notifyListeners();
  }

  Future<({bool ok, String? modelUsed, String message})> testByokApiKey(
    String rawKey,
  ) =>
      _coachEngine.testApiKey(rawKey);

  Future<void> resetAllLocalData() async {
    await cancelFocusSession();
    await _monitor.stop();
    await _store?.clearAllData();
    _trackedApps = {};
    _usageRecords = [];
    _goals = [];
    _sessions = [];
    _dailyProgress = {};
    _ledger = [];
    _streakWallet = _rewardsDomain.syncMonthlyGift(null, _now);
    _achievements = {};
    _chatHistory = [];
    _settings = const UserSettings();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('theta_notification_intro_seen');
    await prefs.remove('theta_usage_intro_seen');
    await prefs.remove('theta_first_run_privacy_seen');
    await refreshPlatformState(reloadApps: true);
    notifyListeners();
  }

  @override
  void dispose() {
    _focusTicker?.cancel();
    _desktopMonitorTicker?.cancel();
    super.dispose();
  }
}

extension _IntClampExt on int {
  int coerceIn(int min, int max) => this < min ? min : (this > max ? max : this);
}
