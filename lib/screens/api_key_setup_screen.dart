import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/api_config.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import 'privacy_policy_screen.dart';

class ApiKeySetupScreen extends StatefulWidget {
  const ApiKeySetupScreen({super.key, required this.controller});

  final ThetaController controller;

  @override
  State<ApiKeySetupScreen> createState() => _ApiKeySetupScreenState();
}

class _ApiKeySetupScreenState extends State<ApiKeySetupScreen> {
  static const _studioUrl = 'https://aistudio.google.com/apikey';

  // Inject the key at build time; do not commit a real API key to source control.
  static const _runtimeEnvApiKey =
      String.fromEnvironment('THETA_GEMINI_API_KEY');

  late final TextEditingController _keyController;
  late bool _enabled;
  bool _obscure = true;
  bool _testing = false;
  ({bool ok, String message})? _testFeedback;

  @override
  void initState() {
    super.initState();
    final settings = widget.controller.settings;
    final configuredKey = settings.byokApiKey.trim().isNotEmpty
        ? settings.byokApiKey
        : (_runtimeEnvApiKey.isNotEmpty
            ? _runtimeEnvApiKey
            : ApiConfig.geminiApiKey);
    _keyController = TextEditingController(text: configuredKey);
    _enabled = settings.aiConsentGranted ||
        settings.byokApiKey.isNotEmpty ||
        _runtimeEnvApiKey.trim().isNotEmpty ||
        ApiConfig.geminiApiKey.trim().isNotEmpty;
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _copyStudioLink() async {
    await Clipboard.setData(const ClipboardData(text: _studioUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã sao chép link Google AI Studio ($_studioUrl).'),
      ),
    );
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty || !mounted) return;
    setState(() {
      _keyController.text = text;
      _enabled = true;
      _testFeedback = null;
    });
  }

  Future<void> _saveOnly() async {
    final trimmedKey = _keyController.text.trim();
    final nextSettings = widget.controller.settings.copyWith(
      aiConsentGranted: _enabled && trimmedKey.isNotEmpty,
      byokApiKey: trimmedKey,
    );
    await widget.controller.updateSettings(nextSettings);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          trimmedKey.isEmpty
              ? 'Đã xóa API Key. MindFlow AI sẽ dùng gợi ý ngoại tuyến.'
              : 'Đã lưu Gemini API Key trên thiết bị.',
        ),
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _testAndSave() async {
    final trimmedKey = _keyController.text.trim();
    if (trimmedKey.isEmpty) {
      setState(() {
        _testFeedback = (
          ok: false,
          message: 'Vui lòng nhập Google AI Studio API Key trước khi xác thực.',
        );
      });
      return;
    }

    setState(() {
      _testing = true;
      _testFeedback = null;
    });

    final result = await widget.controller.testByokApiKey(trimmedKey);
    if (!mounted) return;

    setState(() {
      _testing = false;
      _testFeedback = (ok: result.ok, message: result.message);
    });

    if (result.ok) {
      await widget.controller.updateSettings(
        widget.controller.settings.copyWith(
          aiConsentGranted: true,
          byokApiKey: trimmedKey,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${result.message} Đã lưu API Key.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt Gemini API Key')),
      body: ResponsiveContainer(
        maxWidth: 660,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Guide Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        size: 20,
                        color: p.emerald,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Cách lấy API Key miễn phí từ Google',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _GuideStep(
                    number: '1',
                    title: 'Mở trang Google AI Studio',
                    description:
                        'Truy cập liên kết dưới đây trên trình duyệt và đăng nhập tài khoản Google.',
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            _studioUrl,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.emerald,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _copyStudioLink,
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Sao chép'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _GuideStep(
                    number: '2',
                    title: 'Tạo API Key mới (Free tier)',
                    description:
                        'Nhấn "Create API key" (không cần thẻ tín dụng).',
                  ),
                  const SizedBox(height: 12),
                  const _GuideStep(
                    number: '3',
                    title: 'Dán API Key vào ô bên dưới',
                    description:
                        'Key cá nhân bắt đầu bằng AIza... và được lưu an toàn ngay trên thiết bị của bạn để kết nối AI',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Input Card (Only API Key)
            Material(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _enabled,
                      onChanged: (v) => setState(() => _enabled = v),
                      title: const Text(
                        'Bật trợ lý AI trực tuyến',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Chỉ gửi tóm tắt mục tiêu học tập và câu hỏi của bạn khi trò chuyện.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _keyController,
                      obscureText: _obscure,
                      onChanged: (value) => setState(() {
                        if (value.trim().isNotEmpty) {
                          _enabled = true;
                        }
                        _testFeedback = null;
                      }),
                      decoration: InputDecoration(
                        labelText: 'Google AI Studio API Key',
                        hintText: 'AIza...',
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Dán từ bộ nhớ tạm',
                              onPressed: _pasteFromClipboard,
                              icon: const Icon(
                                Icons.content_paste_rounded,
                                size: 19,
                              ),
                            ),
                            IconButton(
                              tooltip: _obscure ? 'Hiện key' : 'Ẩn key',
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 19,
                              ),
                            ),
                            if (_keyController.text.isNotEmpty)
                              IconButton(
                                tooltip: 'Xóa key',
                                onPressed: () => setState(() {
                                  _keyController.clear();
                                  _testFeedback = null;
                                }),
                                icon: const Icon(Icons.close_rounded, size: 19),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_testFeedback != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _testFeedback!.ok
                              ? p.emeraldSoftBg
                              : p.dangerSoftBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _testFeedback!.ok
                                ? p.emerald.withValues(alpha: 0.45)
                                : p.danger.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _testFeedback!.message,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: _testFeedback!.ok ? p.emerald : p.danger,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _testing ? null : _testAndSave,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: _testing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Xác thực & Lưu API Key'),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: TextButton(
                        onPressed: _testing ? null : _saveOnly,
                        child: const Text('Lưu không cần xác thực trước'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'API Key chỉ lưu cục bộ trên thiết bị của bạn.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const PrivacyPolicyScreen(initialTab: 0),
                              ),
                            );
                          },
                          child: const Text(
                            'Chính sách bảo mật',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  const _GuideStep({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.emeraldSoftBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: p.emerald,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12.5,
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
