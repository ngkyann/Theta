import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/mindflow_cards.dart';
import 'api_key_setup_screen.dart';

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.controller});

  final ThetaController controller;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? quickPrompt]) async {
    final text = (quickPrompt ?? _inputController.text).trim();
    if (text.isEmpty) return;
    if (quickPrompt == null) _inputController.clear();
    await widget.controller.sendCoachMessage(text);
    if (!mounted) return;
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openApiKeySetup() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ApiKeySetupScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final p = context.palette;
          final c = widget.controller;
          final messages = c.chatHistory;
          final usingProxy = c.settings.aiConsentGranted &&
              c.settings.backendProxyUrl.trim().isNotEmpty;
          final usingByok =
              !usingProxy && c.settings.aiConsentGranted && c.hasByokKey;

          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Icon(Icons.smart_toy_outlined, size: 20, color: p.emerald),
                  const SizedBox(width: 8),
                  const Text('MindFlow AI'),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Cài đặt Gemini API Key',
                  onPressed: _openApiKeySetup,
                  icon: const Icon(Icons.key_outlined),
                ),
                if (messages.isNotEmpty)
                  IconButton(
                    tooltip: 'Xóa lịch sử trò chuyện',
                    onPressed: c.clearCoachHistory,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            body: ResponsiveContainer(
              maxWidth: 720,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Material(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: _openApiKeySetup,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: usingByok
                                  ? p.emerald.withValues(alpha: 0.45)
                                  : p.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  usingProxy
                                      ? 'Đã kết nối máy chủ trợ lý AI.'
                                      : usingByok
                                          ? 'Đã kết nối Gemini 3.5 Flash-Lite.'
                                          : 'Đang dùng gợi ý ngoại tuyến · Chạm để kết nối Gemini AI miễn phí.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: p.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: messages.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.smart_toy_outlined,
                                    size: 40,
                                    color: p.emerald,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Hỏi đáp & chia nhỏ mục tiêu học tập',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      ActionChip(
                                        label: const Text('Lập kế hoạch 60p'),
                                        onPressed: () => _send(
                                          'Mình muốn học Toán, phần nguyên hàm. Mình có 60 phút.',
                                        ),
                                      ),
                                      ActionChip(
                                        label: const Text('Hỏi công thức Toán'),
                                        onPressed: () => _send(
                                          'Giải thích công thức nguyên hàm cơ bản',
                                        ),
                                      ),
                                      ActionChip(
                                        label: const Text('Phân tích hôm nay'),
                                        onPressed: () =>
                                            _send('Phân tích thống kê hôm nay'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msg = messages[index];
                              final suggestion = msg.suggestedGoal;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: msg.isUser
                                            ? p.surfaceElevated
                                            : p.surface,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: msg.isUser
                                              ? p.border
                                              : p.emerald.withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              if (!msg.isUser) ...[
                                                Icon(
                                                  Icons.smart_toy_outlined,
                                                  size: 16,
                                                  color: p.emerald,
                                                ),
                                                const SizedBox(width: 6),
                                              ],
                                              Text(
                                                msg.isUser
                                                    ? 'BẠN'
                                                    : 'MindFlow AI',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing:
                                                      msg.isUser ? 0.6 : 0,
                                                  color: msg.isUser
                                                      ? p.textSecondary
                                                      : p.textPrimary,
                                                ),
                                              ),
                                              if (!msg.isUser) ...[
                                                const Spacer(),
                                                if (msg.modelUsed != null)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets
                                                            .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: p.surfaceElevated,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                    ),
                                                    child: Text(
                                                      msg.modelUsed!,
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        color: p.textSecondary,
                                                      ),
                                                    ),
                                                  ),
                                                IconButton(
                                                  tooltip: 'Sao chép câu trả lời',
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  padding: EdgeInsets.zero,
                                                  constraints:
                                                      const BoxConstraints(
                                                    minWidth: 28,
                                                    minHeight: 28,
                                                  ),
                                                  onPressed: () {
                                                    Clipboard.setData(
                                                      ClipboardData(
                                                          text: msg.text),
                                                    );
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                            'Đã sao chép nội dung.'),
                                                      ),
                                                    );
                                                  },
                                                  icon: Icon(
                                                    Icons.copy_rounded,
                                                    size: 15,
                                                    color: p.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            msg.text,
                                            style: const TextStyle(height: 1.45),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (suggestion != null &&
                                        suggestion.steps.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      MicroPlanCard(
                                        subject: suggestion.subject,
                                        topic: suggestion.title,
                                        totalMinutes: suggestion.targetMinutes,
                                        steps: suggestion.steps,
                                        footer: FilledButton.icon(
                                          onPressed: suggestion.applied
                                              ? null
                                              : () => c.applyCoachSuggestedGoal(
                                                    msg,
                                                  ),
                                          icon: Icon(
                                            suggestion.applied
                                                ? Icons.check_rounded
                                                : Icons.add_task_rounded,
                                            size: 18,
                                          ),
                                          label: Text(
                                            suggestion.applied
                                                ? 'Đã thêm vào tab Mục tiêu'
                                                : 'Áp dụng kế hoạch (${suggestion.targetMinutes} phút)',
                                          ),
                                        ),
                                      ),
                                    ] else if (suggestion != null) ...[
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: FilledButton.tonalIcon(
                                          onPressed: suggestion.applied
                                              ? null
                                              : () => c.applyCoachSuggestedGoal(
                                                    msg,
                                                  ),
                                          icon: Icon(
                                            suggestion.applied
                                                ? Icons.check_rounded
                                                : Icons.add_task_rounded,
                                            size: 18,
                                          ),
                                          label: Text(
                                            suggestion.applied
                                                ? 'Đã thêm mục tiêu'
                                                : 'Thêm mục tiêu (${suggestion.targetMinutes}p)',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  if (c.coachBusy) const LinearProgressIndicator(minHeight: 2),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _inputController,
                              onSubmitted: (_) => _send(),
                              decoration: const InputDecoration(
                                hintText: 'Nhập mục tiêu hoặc câu hỏi...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: c.coachBusy ? null : () => _send(),
                            icon: const Icon(Icons.send_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
