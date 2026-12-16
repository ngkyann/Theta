import 'package:flutter/material.dart';

import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import 'api_key_setup_screen.dart';
import 'usage_permission_guide_screen.dart';

class UserGuideScreen extends StatelessWidget {
  const UserGuideScreen({super.key, required this.controller});

  final ThetaController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(title: const Text('Hướng dẫn sử dụng')),
      body: ResponsiveContainer(
        maxWidth: 700,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
          children: [
            // Hero intro card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.emeraldSoftBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.emerald.withValues(alpha: 0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/theta_logo.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.spa_rounded,
                        size: 32,
                        color: p.emerald,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Theta',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Biến thời gian giải trí thành các chặng học tập 5 phút nhẹ nhàng và bền vững.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            _GuideSectionCard(
              step: '1',
              icon: Icons.smartphone_rounded,
              accent: p.sky,
              accentBg: p.skySoftBg,
              title: 'Theo dõi thói quen & Giới hạn',
              bullets: const [
                'Vào tab Thói quen, chọn ứng dụng giải trí muốn theo dõi và đặt giới hạn phút/ngày hoặc giờ nhắc.',
                'Android: Cấp quyền Usage Access để đo tự động và chạy nền minh bạch.',
                'iOS / Web: Chạm nút + bên cạnh ứng dụng để ghi nhận nhanh thời lượng.',
              ],
            ),

            const SizedBox(height: 12),

            _GuideSectionCard(
              step: '2',
              icon: Icons.track_changes_rounded,
              accent: p.emerald,
              accentBg: p.emeraldSoftBg,
              title: 'Mục tiêu & Chặng 5 phút',
              bullets: const [
                'Tạo mục tiêu mới hoặc dùng đề xuất quy đổi từ thời gian giải trí 7 ngày.',
                'Chạm vào từng chặng 5 phút để đánh dấu hoàn thành và nhận +10 điểm thưởng.',
              ],
            ),

            const SizedBox(height: 12),

            _GuideSectionCard(
              step: '3',
              icon: Icons.timer_outlined,
              accent: p.emerald,
              accentBg: p.emeraldSoftBg,
              title: 'Đồng hồ Tập trung',
              bullets: const [
                'Mở Tập trung để đếm ngược hoặc bấm giờ tự do theo mục tiêu đã chọn.',
                'Phiên học từ 30 giây trở lên được cộng vào tổng thời gian hôm nay và điểm thưởng.',
              ],
            ),

            const SizedBox(height: 12),

            _GuideSectionCard(
              step: '4',
              icon: Icons.emoji_events_outlined,
              accent: p.amber,
              accentBg: p.amberSoftBg,
              title: 'Chuỗi ngày & Thống kê',
              bullets: const [
                'Đạt mốc phút học mỗi ngày trước 00:00 để giữ chuỗi (Streak).',
                'Xem tab Thống kê để biết cân bằng Học tập / Giải trí, khung giờ cao điểm và app dùng nhiều nhất.',
              ],
            ),

            const SizedBox(height: 12),

            _GuideSectionCard(
              step: '5',
              icon: Icons.smart_toy_outlined,
              accent: p.sky,
              accentBg: p.skySoftBg,
              title: 'Trợ lý học tập MindFlow AI',
              bullets: const [
                'Chạm biểu tượng AI ở góc trên để hỏi đáp bài học hoặc tự động chia nhỏ kế hoạch 5 phút.',
                'Hoạt động ngay cả khi ngoại tuyến, hoặc kết nối Gemini AI miễn phí bằng API Key cá nhân.',
              ],
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                if (controller.capabilities.isAndroid) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => UsagePermissionGuideScreen(
                              controller: controller,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.security_rounded, size: 18),
                      label: const Text('Quyền Usage Access'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ApiKeySetupScreen(controller: controller),
                        ),
                      );
                    },
                    icon: const Icon(Icons.key_outlined, size: 18),
                    label: const Text('Kết nối Gemini AI'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideSectionCard extends StatelessWidget {
  const _GuideSectionCard({
    required this.step,
    required this.icon,
    required this.accent,
    required this.accentBg,
    required this.title,
    required this.bullets,
  });

  final String step;
  final IconData icon;
  final Color accent;
  final Color accentBg;
  final String title;
  final List<String> bullets;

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
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$step. $title',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...bullets.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      b,
                      style: TextStyle(
                        fontSize: 13,
                        color: p.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
