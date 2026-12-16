import 'package:flutter/material.dart';

import '../domain/date_utils.dart';
import '../models/learning_goal.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';

class FocusSessionScreen extends StatefulWidget {
  const FocusSessionScreen({
    super.key,
    required this.controller,
    this.initialGoal,
    this.initialMinutes,
    this.initialTitle,
  });

  final ThetaController controller;
  final LearningGoal? initialGoal;
  final int? initialMinutes;
  final String? initialTitle;

  @override
  State<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends State<FocusSessionScreen> {
  LearningGoal? _selectedGoal;
  bool _countdownMode = true;
  int _targetMinutes = 25;
  int _breakIntervalMinutes = 25;
  final _titleController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedGoal = widget.initialGoal ?? widget.controller.activeGoals.firstOrNull;
    _targetMinutes =
        (widget.initialMinutes ?? _selectedGoal?.targetMinutes ?? 25).clamp(5, 120);
    _breakIntervalMinutes = widget.controller.settings.breakIntervalMinutes;
    _titleController.text =
        widget.initialTitle ?? _selectedGoal?.title ?? 'Phiên học tập sâu';
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _finishSession() async {
    final result = await widget.controller.completeFocusSession();
    if (!mounted) return;

    if (result.session == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phiên chưa đủ 30 giây nên chưa ghi nhận thời lượng.'),
        ),
      );
      return;
    }

    final unlockedText = result.unlocked.isEmpty
        ? ''
        : ' · Mở khóa ${result.unlocked.map((e) => e.title).join(', ')}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã lưu ${result.session!.validMinutes} phút học (+${result.pointsAwarded} điểm)$unlockedText',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final draft = widget.controller.activeDraft;
          final now = DateTime.now();

          return Scaffold(
            appBar: AppBar(title: const Text('Đồng hồ học tập')),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (draft == null)
                    _buildSetupCard(context)
                  else
                    _buildRunningCard(context, draft.elapsedSecondsAt(now)),
                  const SizedBox(height: 16),
                  _buildRecentSessions(context),
                ],
              ),
            ),
          );
        },
      );

  Widget _buildSetupCard(BuildContext context) {
    final p = context.palette;
    final goals = widget.controller.activeGoals;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CHUẨN BỊ PHIÊN TẬP TRUNG',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          if (goals.isNotEmpty) ...[
            DropdownButtonFormField<String?>(
              initialValue: _selectedGoal?.id,
              decoration: const InputDecoration(labelText: 'Gắn với mục tiêu'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Tự học tự do (không gắn mục tiêu)'),
                ),
                ...goals.map(
                  (g) => DropdownMenuItem<String?>(
                    value: g.id,
                    child: Text('${g.title} (${g.targetMinutes}p)'),
                  ),
                ),
              ],
              onChanged: (id) {
                final match = goals.where((g) => g.id == id).firstOrNull;
                setState(() {
                  _selectedGoal = match;
                  if (match != null) {
                    _titleController.text = match.title;
                    _targetMinutes = match.targetMinutes;
                  }
                });
              },
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Nội dung / Chủ đề phiên học',
              hintText: 'Ví dụ: Đọc tài liệu Flutter, Luyện nghe IELTS...',
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Đếm ngược'),
                icon: Icon(Icons.hourglass_bottom_rounded),
              ),
              ButtonSegment(
                value: false,
                label: Text('Đếm tiến'),
                icon: Icon(Icons.timer_outlined),
              ),
            ],
            selected: {_countdownMode},
            onSelectionChanged: (v) => setState(() => _countdownMode = v.first),
          ),
          if (_countdownMode) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Thời lượng mục tiêu',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '$_targetMinutes phút',
                  style: TextStyle(
                    color: p.emerald,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            Slider(
              value: _targetMinutes.toDouble(),
              min: 5,
              max: 120,
              divisions: 23,
              label: '$_targetMinutes phút',
              onChanged: (v) => setState(() => _targetMinutes = v.round()),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [5, 15, 25, 45, 60]
                  .map(
                    (m) => ChoiceChip(
                      label: Text('$m phút'),
                      selected: _targetMinutes == m,
                      onSelected: (_) => setState(() => _targetMinutes = m),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nhắc nghỉ giữa phiên mỗi',
                style: TextStyle(color: p.textSecondary),
              ),
              DropdownButton<int>(
                value: _breakIntervalMinutes,
                items: const [15, 25, 30, 45, 60]
                    .map((m) => DropdownMenuItem(value: m, child: Text('$m phút')))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _breakIntervalMinutes = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              widget.controller.startFocusSession(
                goal: _selectedGoal,
                customTitle: _titleController.text,
                targetMinutes: _targetMinutes,
                countdownMode: _countdownMode,
                breakIntervalMinutes: _breakIntervalMinutes,
              );
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Bắt đầu phiên học'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRunningCard(BuildContext context, int elapsedSeconds) {
    final p = context.palette;
    final draft = widget.controller.activeDraft!;
    final targetSeconds = draft.targetMinutes * 60;
    final displaySeconds = draft.countdownMode
        ? (targetSeconds - elapsedSeconds).clamp(0, targetSeconds)
        : elapsedSeconds;
    final progress = draft.countdownMode && targetSeconds > 0
        ? (elapsedSeconds / targetSeconds).clamp(0.0, 1.0)
        : null;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: draft.isPaused
              ? p.amber.withValues(alpha: 0.6)
              : p.emerald.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: draft.isPaused ? p.amberSoftBg : p.emeraldSoftBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              draft.isPaused ? 'ĐANG TẠM DỪNG' : 'ĐANG TẬP TRUNG',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: draft.isPaused ? p.amber : p.emerald,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            draft.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 210,
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 204,
                  height: 204,
                  child: CircularProgressIndicator(
                    value: progress ?? 1.0,
                    strokeWidth: 8,
                    strokeCap: StrokeCap.round,
                    color: draft.isPaused ? p.amber : p.emerald,
                    backgroundColor: p.surfaceElevated,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ThetaDateUtils.formatHms(displaySeconds),
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      draft.countdownMode ? 'Còn lại' : 'Đã tập trung',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            draft.countdownMode
                ? 'Đã học ${ThetaDateUtils.formatHms(elapsedSeconds)} / ${draft.targetMinutes} phút'
                : 'Đang ghi nhận thời lượng tự do',
            style: TextStyle(color: p.textSecondary),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.controller.togglePauseFocusSession,
                  icon: Icon(
                    draft.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  ),
                  label: Text(draft.isPaused ? 'Tiếp tục' : 'Tạm dừng'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _finishSession,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Hoàn thành'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Hủy phiên đang chạy?'),
                  content: const Text(
                    'Thời gian của phiên hiện tại sẽ không được lưu nếu bạn hủy.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Giữ lại'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Hủy phiên'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await widget.controller.cancelFocusSession();
              }
            },
            child: Text(
              'Hủy phiên',
              style: TextStyle(color: p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSessions(BuildContext context) {
    final p = context.palette;
    final recent = widget.controller.sessions.take(6).toList();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PHIÊN HỌC GẦN ĐÂY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            Text(
              'Chưa có phiên học nào được lưu. Hoàn thành phiên đầu tiên để nhận điểm thưởng và mở khóa huy hiệu.',
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            )
          else
            ...recent.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                      color: p.emerald,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${s.dateKey} · ${s.status.label}',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${s.validMinutes}p',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.emerald,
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
