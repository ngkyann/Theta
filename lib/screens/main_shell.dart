import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/streak_sheet.dart';
import 'achievements_tab.dart';
import 'coach_screen.dart';
import 'focus_session_screen.dart';
import 'goals_tab.dart';
import 'habits_tab.dart';
import 'home_tab.dart';
import 'privacy_policy_screen.dart';
import 'settings_screen.dart';
import 'stats_tab.dart';
import 'usage_permission_guide_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.controller});

  final ThetaController? controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  late final ThetaController _controller;
  late final bool _ownsController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? ThetaController();
    _initAndOnboard();
  }

  Future<void> _initAndOnboard() async {
    if (_controller.loading) {
      await _controller.initialize();
    }
    if (!mounted) return;
    await _showPermissionOnboarding();
  }

  Future<void> _showPermissionOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    final caps = _controller.capabilities;
    final notifSeen = prefs.getBool('theta_notification_intro_seen') == true;
    if (caps.supportsLocalNotifications &&
        !_controller.notificationsGranted &&
        !notifSeen &&
        (caps.isAndroid || caps.isIos)) {
      // Immediately ask for notification permission on first launch.
      await prefs.setBool('theta_notification_intro_seen', true);
      await _controller.requestNotificationPermission();
    }

    if (!mounted) return;
    final privacySeen = prefs.getBool('theta_first_run_privacy_seen') == true;
    if (!privacySeen) {
      final action = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _FirstRunPrivacyDialog(
          showUsagePrompt: caps.isAndroid && !_controller.usageGranted,
        ),
      );
      await prefs.setBool('theta_first_run_privacy_seen', true);
      await prefs.setBool('theta_usage_intro_seen', true);
      if (!mounted) return;
      if (action == 'policy') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const PrivacyPolicyScreen(initialTab: 0),
          ),
        );
      } else if (action == 'usage' &&
          caps.isAndroid &&
          !_controller.usageGranted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                UsagePermissionGuideScreen(controller: _controller),
          ),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refreshPermissionsOnResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _openFocus() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FocusSessionScreen(controller: _controller),
      ),
    );
  }

  void _openCoach() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CoachScreen(controller: _controller),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(controller: _controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final p = context.palette;
          return Scaffold(
            appBar: AppBar(
              titleSpacing: 16,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      'assets/images/theta_logo.png',
                      width: 28,
                      height: 28,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 28,
                        height: 28,
                        color: p.emeraldSoftBg,
                        child: Icon(
                          Icons.spa_rounded,
                          size: 16,
                          color: p.emerald,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Theta',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
              actions: [
                // Clickable Streak badge
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    color: p.amberSoftBg,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      onTap: () => showStreakSheet(context, _controller),
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 16,
                              color: p.amber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_controller.streak.currentStreak}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: p.amber,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Reward Points badge
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.emeraldSoftBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.stars_rounded,
                          size: 15,
                          color: p.emerald,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_controller.pointBalance}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: p.emerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cài đặt',
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined, size: 22),
                ),
                const SizedBox(width: 2),
              ],
            ),
            body: _controller.loading
                ? const Center(child: CircularProgressIndicator())
                : Stack(
                    children: [
                      IndexedStack(
                        index: _selectedIndex,
                        children: [
                          HomeTab(
                            controller: _controller,
                            onNavigateTab: (index) =>
                                setState(() => _selectedIndex = index),
                            onOpenFocus: _openFocus,
                            onOpenCoach: _openCoach,
                          ),
                          HabitsTab(controller: _controller),
                          GoalsTab(controller: _controller),
                          AchievementsTab(controller: _controller),
                          StatsTab(controller: _controller),
                        ],
                      ),
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: Tooltip(
                          message: 'MindFlow AI',
                          child: Material(
                            color: p.emerald,
                            elevation: 4,
                            shape: const CircleBorder(),
                            child: InkWell(
                              onTap: _openCoach,
                              customBorder: const CircleBorder(),
                              child: const SizedBox(
                                width: 52,
                                height: 52,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.smart_toy_outlined,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                    Text(
                                      'AI',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        height: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
            bottomNavigationBar: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_controller.saving) const LinearProgressIndicator(minHeight: 2),
                Container(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: p.border, width: 1)),
                  ),
                  child: NavigationBar(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (i) =>
                        setState(() => _selectedIndex = i),
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded),
                        label: 'Trang chủ',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.smartphone_rounded),
                        selectedIcon: Icon(Icons.smartphone_rounded),
                        label: 'Thói quen',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.track_changes_rounded),
                        selectedIcon: Icon(Icons.track_changes_rounded),
                        label: 'Mục tiêu',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.emoji_events_outlined),
                        selectedIcon: Icon(Icons.emoji_events_rounded),
                        label: 'Thành tích',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.bar_chart_rounded),
                        selectedIcon: Icon(Icons.bar_chart_rounded),
                        label: 'Thống kê',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class _FirstRunPrivacyDialog extends StatelessWidget {
  const _FirstRunPrivacyDialog({required this.showUsagePrompt});

  final bool showUsagePrompt;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AlertDialog(
      icon: Icon(Icons.verified_user_outlined, size: 30, color: p.emerald),
      title: const Text('Chính sách bảo mật Theta'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PrivacyBullet(
              icon: Icons.query_stats_rounded,
              color: p.sky,
              title: 'Quyền theo dõi ứng dụng (Usage Access)',
              body:
                  'Theta chỉ đọc tổng thời lượng và số lần mở các ứng dụng để lập thống kê và gửi thông báo nhắc giới hạn do bạn tự đặt. Tuyệt đối KHÔNG đọc nội dung màn hình, tin nhắn, thao tác phím hay mật khẩu.',
            ),
            const SizedBox(height: 10),
            _PrivacyBullet(
              icon: Icons.devices_outlined,
              color: p.emerald,
              title: 'Lưu trữ cục bộ trên thiết bị',
              body:
                  'Mục tiêu, lịch sử học tập và điểm thưởng chỉ lưu trên máy của bạn; Theta không thu thập tài khoản, vị trí hay danh bạ.',
            ),
            const SizedBox(height: 10),
            _PrivacyBullet(
              icon: Icons.smart_toy_outlined,
              color: p.amber,
              title: 'Trợ lý MindFlow AI (tùy chọn)',
              body:
                  'Chỉ gửi câu hỏi học tập khi bạn chủ động bật AI và nhập API Key Google AI Studio cá nhân.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, 'policy'),
          child: const Text('Xem chi tiết'),
        ),
        if (showUsagePrompt) ...[
          TextButton(
            onPressed: () => Navigator.pop(context, 'later'),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'usage'),
            child: const Text('Cấp quyền'),
          ),
        ] else
          FilledButton(
            onPressed: () => Navigator.pop(context, 'ok'),
            child: const Text('Tôi đã hiểu'),
          ),
      ],
    );
  }
}

class _PrivacyBullet extends StatelessWidget {
  const _PrivacyBullet({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: TextStyle(
                  fontSize: 12,
                  color: p.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
