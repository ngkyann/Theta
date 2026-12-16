import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({
    super.key,
    this.initialTab = 0,
  });

  /// 0 = Chính sách bảo mật, 1 = Điều khoản & Minh bạch
  final int initialTab;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        initialIndex: initialTab.clamp(0, 1),
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Bảo mật & Pháp lý'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Chính sách bảo mật'),
                Tab(text: 'Điều khoản sử dụng'),
              ],
            ),
          ),
          body: const ResponsiveContainer(
            maxWidth: 720,
            child: TabBarView(
              children: [
                _PrivacyPolicyTab(),
                _TermsOfUseTab(),
              ],
            ),
          ),
        ),
      );
}

class _PrivacyPolicyTab extends StatelessWidget {
  const _PrivacyPolicyTab();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
      children: [
        _IntroBanner(
          icon: Icons.verified_user_outlined,
          color: p.emerald,
          bgColor: p.emeraldSoftBg,
          title: 'Cam kết bảo mật dữ liệu tại thiết bị',
          body:
              'Theta được thiết kế theo nguyên tắc ưu tiên quyền riêng tư: dữ liệu thói quen, mục tiêu học tập và thống kê sử dụng được lưu trữ cục bộ ngay trên thiết bị của bạn.',
        ),
        const SizedBox(height: 14),
        const _PolicyCard(
          number: '1',
          title: 'Dữ liệu được lưu trữ cục bộ',
          body:
              '• Thời gian học tập, mục tiêu, nhật ký phiên tập trung, điểm thưởng, chuỗi ngày và quy tắc giới hạn được lưu trực tiếp trong bộ nhớ ứng dụng trên thiết bị.\n'
              '• Theta không yêu cầu đăng nhập tài khoản, không thu thập họ tên, số điện thoại, vị trí GPS hay danh bạ.',
        ),
        const SizedBox(height: 12),
        const _PolicyCard(
          number: '2',
          title: 'Quyền Truy cập Thông tin Sử dụng (Usage Access · Android)',
          body:
              '• Khi bạn chủ động cấp quyền Usage Access, Theta chỉ đọc thời lượng sử dụng và số lần mở các ứng dụng được cài đặt để lập biểu đồ 7 ngày, phát hiện khung giờ cao điểm và nhắc nhở khi đạt ngưỡng thời gian.\n'
              '• Theta tuyệt đối KHÔNG đọc nội dung màn hình, tin nhắn, thao tác bàn phím, mật khẩu hay dữ liệu bên trong bất kỳ ứng dụng nào khác.',
        ),
        const SizedBox(height: 12),
        const _PolicyCard(
          number: '3',
          title: 'Dịch vụ chạy nền & Quyền thông báo',
          body:
              '• Dịch vụ chạy nền chỉ hoạt động khi bạn bật cho phép trong Cài đặt và đã cấp quyền Usage Access, luôn hiển thị thông báo minh bạch "Theta · Đang theo dõi" trên thanh trạng thái.\n'
              '• Quyền thông báo chỉ dùng để gửi nhắc nhở giới hạn ứng dụng và nhắc nghỉ giữa phiên học.',
        ),
        const SizedBox(height: 12),
        const _PolicyCard(
          number: '4',
          title: 'Trợ lý AI MindFlow & Google Gemini API',
          body:
              '• Tính năng trò chuyện AI trực tuyến chỉ hoạt động khi bạn chủ động bật và nhập Google AI Studio API Key cá nhân.\n'
              '• API Key được lưu cục bộ trên thiết bị của bạn và chỉ gửi trực tiếp tới máy chủ Google Gemini API khi bạn gửi tin nhắn.\n'
              '• Mỗi lượt hỏi AI chỉ đính kèm câu hỏi của bạn cùng tóm tắt số liệu học tập/giải trí tối thiểu để gợi ý kế hoạch; không gửi danh sách liên hệ hay dữ liệu nhạy cảm.\n'
              '• Khi sử dụng API Key cá nhân, yêu cầu xử lý tuân theo Điều khoản Dịch vụ và Chính sách Quyền riêng tư của Google AI.',
        ),
        const SizedBox(height: 12),
        const _PolicyCard(
          number: '5',
          title: 'Quyền kiểm soát và xóa dữ liệu',
          body:
              'Bạn có toàn quyền:\n'
              '• Tắt theo dõi nền bất kỳ lúc nào trong Cài đặt.\n'
              '• Thu hồi quyền Usage Access hoặc Thông báo trong Cài đặt hệ thống.\n'
              '• Xóa API Key, xóa lịch sử trò chuyện AI hoặc xóa toàn bộ dữ liệu cục bộ ngay trong Cài đặt → Dữ liệu & Pháp lý.',
        ),
        const SizedBox(height: 16),
        Text(
          'Cập nhật lần cuối: 12/2026 · Ứng dụng Theta',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: p.textSecondary),
        ),
      ],
    );
  }
}

class _TermsOfUseTab extends StatelessWidget {
  const _TermsOfUseTab();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
      children: [
        _IntroBanner(
          icon: Icons.gavel_rounded,
          color: p.sky,
          bgColor: p.skySoftBg,
          title: 'Điều khoản & Phạm vi hoạt động minh bạch',
          body:
              'Vui lòng đọc các nguyên tắc hoạt động dưới đây để hiểu đúng về tính năng và giới hạn kỹ thuật của Theta trên từng hệ điều hành.',
        ),
        const SizedBox(height: 14),
        const _PolicyCard(
          number: '1',
          title: 'Mục đích sử dụng',
          body:
              'Theta là công cụ hỗ trợ quản lý thói quen giải trí, theo dõi thời gian tập trung và chia nhỏ mục tiêu học tập. Nội dung từ MindFlow AI chỉ mang tính tham khảo hỗ trợ học tập.',
        ),
        const SizedBox(height: 12),
        const _PolicyCard(
          number: '2',
          title: 'Minh bạch giới hạn kỹ thuật theo nền tảng',
          body:
              '• Trên Android: Theta đo thời lượng ứng dụng và gửi thông báo nhắc nhở khi bạn chạm ngưỡng tự đặt. Theta không tự ý khóa cứng, gỡ cài đặt hay can thiệp vào quyền điều khiển thiết bị của bạn.\n'
              '• Trên iOS và Web: Do giới hạn bảo mật của trình duyệt và hệ điều hành, người dùng ghi nhận thời lượng giải trí thủ công hoặc dùng đồng hồ tập trung và kế hoạch học tập.',
        ),
        const SizedBox(height: 12),
        const _PolicyCard(
          number: '3',
          title: 'Điểm thưởng & Chuỗi ngày (Streak)',
          body:
              '• Điểm thưởng chỉ được tạo ra khi bạn hoàn thành phiên học tập hoặc chặng mục tiêu, chỉ có giá trị sử dụng nội bộ trong ứng dụng (như khôi phục chuỗi ngày) và không có giá trị quy đổi tiền tệ.\n'
              '• Việc khôi phục chuỗi ngày luôn hiển thị chi phí trước và chỉ thực hiện khi bạn xác nhận.',
        ),
        const SizedBox(height: 12),
        const _PolicyCard(
          number: '4',
          title: 'Trách nhiệm về API Key cá nhân',
          body:
              'Nếu bạn sử dụng tính năng AI trực tuyến bằng Google AI Studio API Key của mình, bạn tự quản lý hạn mức sử dụng (quota) và tuân thủ chính sách sử dụng hợp lệ của Google.',
        ),
      ],
    );
  }
}

class _IntroBanner extends StatelessWidget {
  const _IntroBanner({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textPrimary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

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
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: p.emeraldSoftBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  number,
                  style: TextStyle(
                    color: p.emerald,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              color: p.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
