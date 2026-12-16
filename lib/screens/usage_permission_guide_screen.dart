import 'package:flutter/material.dart';

import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import 'privacy_policy_screen.dart';

class UsagePermissionGuideScreen extends StatelessWidget {
  const UsagePermissionGuideScreen({super.key, required this.controller});

  final ThetaController controller;

  Future<void> _openUsageSettings(BuildContext context) async {
    if (!controller.capabilities.isAndroid) {
      _showWebNotice(context);
      return;
    }
    await controller.openUsageAccessSettings();
  }

  Future<void> _openAppDetails(BuildContext context) async {
    if (!controller.capabilities.isAndroid) {
      _showWebNotice(context);
      return;
    }
    await controller.openAppDetailsSettings();
  }

  void _showWebNotice(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Mở cài đặt hệ thống chỉ khả dụng trên thiết bị Android.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final granted = controller.usageGranted;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Hướng dẫn bật Usage Access'),
            actions: [
              IconButton(
                tooltip: 'Kiểm tra lại quyền',
                onPressed: () => controller.refreshPermissionsOnResume(),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: ResponsiveContainer(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              children: [
                // Live permission status card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: granted
                        ? p.emerald.withValues(alpha: 0.10)
                        : p.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: granted
                          ? p.emerald.withValues(alpha: 0.35)
                          : p.amber.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        granted
                            ? Icons.verified_user_rounded
                            : Icons.security_update_warning_rounded,
                        color: granted ? p.emerald : p.amber,
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              granted
                                  ? 'Đã bật quyền Usage Access'
                                  : 'Chưa bật quyền Usage Access',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              granted
                                  ? 'Đã sẵn sàng thống kê và theo dõi nền.'
                                  : 'Trên Android 13+, nếu nút gạt bị khóa bởi "Cài đặt bị hạn chế", hãy làm theo 3 bước bên dưới.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                _GuideStepCard(
                  stepNumber: 1,
                  title: 'Vào quyền truy cập thông tin sử dụng và bật',
                  description:
                      'Mở "Truy cập dữ liệu sử dụng", chọn Theta và bật.\nNếu bị chặn bởi "Cài đặt bị hạn chế", hãy thực hiện Bước 2.',
                  accentColor: p.sky,
                  buttonLabel: 'Mở Quyền truy cập sử dụng',
                  buttonIcon: Icons.query_stats_rounded,
                  onPressed: () => _openUsageSettings(context),
                ),

                const SizedBox(height: 12),

                _GuideStepCard(
                  stepNumber: 2,
                  title: 'NẾU bị chặn: Vào Thông tin ứng dụng và bật Cho phép',
                  description:
                      'Mở Thông tin ứng dụng → nhấn ⋮ ở góc trên phải → chọn "Cho phép các chế độ cài đặt bị hạn chế" → xác nhận.',
                  accentColor: p.amber,
                  buttonLabel: 'Mở Thông tin ứng dụng Theta',
                  buttonIcon: Icons.app_settings_alt_rounded,
                  onPressed: () => _openAppDetails(context),
                ),

                const SizedBox(height: 12),

                _GuideStepCard(
                  stepNumber: 3,
                  title: 'Quay lại Quyền truy cập sử dụng và mở lên',
                  description:
                      'Quay lại Quyền truy cập thông tin sử dụng và bật Theta.',
                  accentColor: p.emerald,
                  buttonLabel: 'Quay lại Quyền truy cập sử dụng',
                  buttonIcon: Icons.check_circle_outline_rounded,
                  onPressed: () => _openUsageSettings(context),
                ),

                const SizedBox(height: 16),

                OutlinedButton.icon(
                  onPressed: () => controller.refreshPermissionsOnResume(),
                  icon: const Icon(Icons.sync_rounded),
                  label: Text(
                    granted ? 'Đã cấp quyền · Kiểm tra lại' : 'Tôi đã bật · Kiểm tra lại',
                  ),
                ),

                const SizedBox(height: 8),

                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const PrivacyPolicyScreen(initialTab: 0),
                        ),
                      );
                    },
                    icon: const Icon(Icons.privacy_tip_outlined, size: 17),
                    label: const Text('Cam kết bảo mật dữ liệu Usage Access'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GuideStepCard extends StatelessWidget {
  const _GuideStepCard({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.buttonLabel,
    required this.buttonIcon,
    required this.onPressed,
  });

  final int stepNumber;
  final String title;
  final String description;
  final Color accentColor;
  final String buttonLabel;
  final IconData buttonIcon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$stepNumber',
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: onPressed,
              icon: Icon(buttonIcon, size: 18),
              label: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
  }
}
