import 'package:flutter/material.dart';

import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import 'api_key_setup_screen.dart';
import 'privacy_policy_screen.dart';
import 'usage_permission_guide_screen.dart';
import 'user_guide_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final ThetaController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final p = context.palette;
          final s = controller.settings;
          final caps = controller.capabilities;

          return Scaffold(
            appBar: AppBar(title: const Text('Cài đặt & Quyền riêng tư')),
            body: ResponsiveContainer(
              maxWidth: 680,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                children: [
                  const _SectionHeader('GIAO DIỆN'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Chế độ hiển thị',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                  value: 'system',
                                  label: Text('Hệ thống'),
                                  icon: Icon(
                                    Icons.brightness_auto_rounded,
                                    size: 17,
                                  ),
                                ),
                                ButtonSegment(
                                  value: 'light',
                                  label: Text('Sáng'),
                                  icon: Icon(
                                    Icons.light_mode_outlined,
                                    size: 17,
                                  ),
                                ),
                                ButtonSegment(
                                  value: 'dark',
                                  label: Text('Tối'),
                                  icon: Icon(
                                    Icons.dark_mode_outlined,
                                    size: 17,
                                  ),
                                ),
                              ],
                              selected: {s.themeMode},
                              onSelectionChanged: (v) {
                                controller.updateSettings(
                                  s.copyWith(themeMode: v.first),
                                );
                              },
                              showSelectedIcon: false,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SectionHeader('THEO DÕI NỀN & QUYỀN HỆ THỐNG'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    child: Column(
                      children: [
                        if (caps.isAndroid) ...[
                          SwitchListTile(
                            secondary: Icon(
                              Icons.sensors_rounded,
                              color: controller.isBackgroundMonitorActive
                                  ? p.emerald
                                  : p.textSecondary,
                            ),
                            value: s.backgroundMonitorEnabled,
                            onChanged: (v) => controller.updateSettings(
                              s.copyWith(backgroundMonitorEnabled: v),
                            ),
                            title: const Text(
                              'Chạy nền theo dõi ứng dụng',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              controller.isBackgroundMonitorActive
                                  ? 'Hiển thị "Theta · Đang theo dõi" trên thanh thông báo'
                                  : controller.usageGranted
                                      ? 'Đã tắt chạy nền'
                                      : 'Cần bật Usage Access',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const Divider(height: 1),
                        ],
                        ListTile(
                          leading: Icon(
                            Icons.security_rounded,
                            color:
                                controller.usageGranted ? p.emerald : p.amber,
                          ),
                          title: const Text(
                            'Hướng dẫn bật quyền Usage Access',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Mở "Cài đặt bị hạn chế" & cấp quyền 3 bước',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (caps.isAndroid)
                                _StatusPill(
                                  text: controller.usageGranted
                                      ? 'Đã bật'
                                      : 'Chưa bật',
                                  ok: controller.usageGranted,
                                ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: p.textSecondary,
                              ),
                            ],
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UsagePermissionGuideScreen(
                                  controller: controller,
                                ),
                              ),
                            );
                          },
                        ),
                        if (caps.supportsLocalNotifications) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(
                              Icons.notifications_active_outlined,
                              color: controller.notificationsGranted
                                  ? p.emerald
                                  : p.amber,
                            ),
                            title: const Text(
                              'Quyền thông báo',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              controller.notificationsGranted
                                  ? 'Đã bật thông báo nhắc học'
                                  : 'Chạm để cấp quyền thông báo',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: _StatusPill(
                              text: controller.notificationsGranted
                                  ? 'Đã bật'
                                  : 'Chưa bật',
                              ok: controller.notificationsGranted,
                            ),
                            onTap: controller.requestNotificationPermission,
                          ),
                        ],
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: p.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Nền tảng ${caps.platformName.toUpperCase()}: ${caps.trackingTransparencySummary}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SectionHeader('MỤC TIÊU CHUỖI & PHIÊN HỌC'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.local_fire_department_outlined,
                            color: p.amber,
                          ),
                          title: const Text(
                            'Thời gian giữ chuỗi/ngày',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Mốc hoàn thành trước 00:00 mỗi ngày',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: DropdownButton<int>(
                            value: s.dailyStreakMinMinutes,
                            underline: const SizedBox.shrink(),
                            items: const [10, 15, 20, 30, 45, 60]
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text('$m phút'),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                controller.updateSettings(
                                  s.copyWith(dailyStreakMinMinutes: v),
                                );
                              }
                            },
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: Icon(
                            Icons.coffee_outlined,
                            color: p.emerald,
                          ),
                          value: s.breakRemindersEnabled,
                          onChanged: (v) => controller.updateSettings(
                            s.copyWith(breakRemindersEnabled: v),
                          ),
                          title: const Text(
                            'Nhắc nghỉ giữa phiên học',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Nhắc mỗi ${s.breakIntervalMinutes} phút khi học',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SectionHeader('TRỢ LÝ HỌC TẬP AI'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    child: ListTile(
                      leading: Icon(Icons.key_outlined, color: p.emerald),
                      title: const Text(
                        'Cài đặt Gemini API Key miễn phí',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        controller.hasByokKey && s.aiConsentGranted
                            ? 'Đã kết nối · gemini-3.5-flash-lite'
                            : 'Hướng dẫn lấy API Key Google AI Studio miễn phí',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textSecondary,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ApiKeySetupScreen(controller: controller),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SectionHeader('HƯỚNG DẪN & PHÁP LÝ'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.menu_book_outlined,
                            color: p.emerald,
                          ),
                          title: const Text(
                            'Hướng dẫn sử dụng Theta',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Thói quen, chặng 5 phút, đồng hồ & MindFlow AI',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: p.textSecondary,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    UserGuideScreen(controller: controller),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.privacy_tip_outlined,
                            color: p.emerald,
                          ),
                          title: const Text(
                            'Chính sách bảo mật & Quyền riêng tư',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Lưu trữ cục bộ & minh bạch dữ liệu thiết bị',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: p.textSecondary,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const PrivacyPolicyScreen(initialTab: 0),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.description_outlined,
                            color: p.sky,
                          ),
                          title: const Text(
                            'Điều khoản sử dụng & Minh bạch',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Phạm vi hỗ trợ trên Android, iOS và trình duyệt',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: p.textSecondary,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const PrivacyPolicyScreen(initialTab: 1),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.info_outline_rounded,
                            color: p.textSecondary,
                          ),
                          title: const Text(
                            'Phiên bản ứng dụng',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: Text(
                            '1.0.0',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  const _SectionHeader('DỮ LIỆU CỤC BỘ'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    child: ListTile(
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: p.danger,
                      ),
                      title: Text(
                        'Đặt lại toàn bộ dữ liệu cục bộ',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.danger,
                        ),
                      ),
                      subtitle: const Text(
                        'Xóa mục tiêu, phiên học, điểm và quy tắc trên máy',
                        style: TextStyle(fontSize: 12),
                      ),
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Xóa toàn bộ dữ liệu?'),
                            content: const Text(
                              'Thao tác này sẽ xóa toàn bộ mục tiêu, phiên học, điểm thưởng, streak và quy tắc trên thiết bị.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Hủy'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Xóa dữ liệu'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await controller.resetAllLocalData();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Đã đặt lại toàn bộ dữ liệu cục bộ.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
        ),
        child: child,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text, required this.ok});
  final String text;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ok ? p.emeraldSoftBg : p.amberSoftBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: ok ? p.emerald : p.amber,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: context.palette.textSecondary,
          ),
        ),
      );
}
