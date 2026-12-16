import 'package:flutter/material.dart';

import '../domain/date_utils.dart';
import '../models/learning_goal.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/mindflow_cards.dart';
import 'focus_session_screen.dart';

class GoalsTab extends StatefulWidget {
  const GoalsTab({super.key, required this.controller});

  final ThetaController controller;

  @override
  State<GoalsTab> createState() => _GoalsTabState();
}

class _GoalsTabState extends State<GoalsTab> {
  late double _conversionRatio;
  bool _showCycleModel = false;

  @override
  void initState() {
    super.initState();
    _conversionRatio = widget.controller.settings.defaultConversionRatio;
  }

  Future<void> _openGoalEditor({
    LearningGoal? existing,
    int? initialMinutes,
    String? initialTitle,
    String? initialSubject,
    GoalSource source = GoalSource.manual,
    double? conversionRatio,
  }) async {
    final saved = await showModalBottomSheet<LearningGoal>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _GoalEditorSheet(
        controller: widget.controller,
        existing: existing,
        initialMinutes: initialMinutes,
        initialTitle: initialTitle,
        initialSubject: initialSubject,
        source: source,
        conversionRatio: conversionRatio,
      ),
    );
    if (saved != null && mounted) {
      await widget.controller.saveGoal(saved);
    }
  }

  Future<void> _handleStepTap(LearningGoal goal, LearningStep step) async {
    if (step.completed) return;
    final res = await widget.controller.completeGoalStep(goal, step);
    if (!mounted) return;

    await showInstantRewardDialog(
      context,
      pointsAwarded: res.pointsAwarded,
      completedSteps: res.completedSteps,
      totalSteps: res.totalSteps,
      isBreak: step.isBreak,
    );

    if (res.allStudyStepsDone && mounted) {
      final totalStudyTasks = goal.steps.where((s) => !s.isBreak).length;
      await showPlanSummaryDialog(
        context,
        subject: goal.subject,
        completedStudyTasks: totalStudyTasks,
        totalStudyTasks: totalStudyTasks,
        studyMinutes: res.totalStudyMinutes,
        breakMinutes: res.totalBreakMinutes,
        totalPoints: res.totalPlanPoints,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = widget.controller;
    final proposal = c.buildAutoGoalProposal(_conversionRatio);
    final todayKey = c.todayKey;
    final completedIds = c.todayProgress.completedGoalIds.toSet();

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Auto-conversion planner card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.emerald.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      size: 20,
                      color: p.emerald,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Đề xuất từ thời gian giải trí',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${(_conversionRatio * 100).round()}%',
                      style: TextStyle(
                        color: p.emerald,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  proposal.explanation,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                    height: 1.4,
                  ),
                ),
                Slider(
                  value: _conversionRatio,
                  min: 0.10,
                  max: 0.60,
                  divisions: 10,
                  label: '${(_conversionRatio * 100).round()}%',
                  onChanged: (v) => setState(() => _conversionRatio = v),
                ),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final id =
                              'goal_${DateTime.now().microsecondsSinceEpoch}';
                          final steps = c.goalPlanner.generateMicroPlan(
                            topic: 'Học tập chuyển đổi',
                            subject: 'Tập trung',
                            totalMinutes: proposal.proposedStudyMinutes,
                            startHour: c.analytics.peakHour ?? 19,
                            idPrefix: id,
                          );
                          final goal = proposal.toGoal(
                            id: id,
                            now: DateTime.now(),
                            steps: steps,
                          );
                          await c.saveGoal(goal);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Đã thêm mục tiêu ${goal.targetMinutes} phút/ngày (${steps.length} chặng).',
                              ),
                            ),
                          );
                        },
                        child: Text(
                          'Áp dụng (${proposal.proposedStudyMinutes} phút)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => _openGoalEditor(
                        initialTitle: 'Chuyển đổi thời gian giải trí',
                        initialSubject: 'Tự học',
                        initialMinutes: proposal.proposedStudyMinutes,
                        source: GoalSource.autoSuggested,
                        conversionRatio: _conversionRatio,
                      ),
                      child: const Text('Tùy chỉnh'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kế hoạch học tập của bạn',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => _openGoalEditor(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tạo mới'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (c.goals.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.track_changes_rounded,
                    size: 40,
                    color: p.textMuted,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Chưa có mục tiêu học tập nào',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tạo mục tiêu mới để tự động chia nhỏ thành các chặng 5 phút (+10 điểm/chặng), hoặc áp dụng đề xuất ở trên.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            ...c.goals.map((goal) {
              final minutesToday = c.sessions
                  .where((s) => s.dateKey == todayKey && s.goalId == goal.id)
                  .fold<int>(0, (sum, s) => sum + s.validMinutes);
              final isDoneToday = completedIds.contains(goal.id);

              if (goal.steps.isNotEmpty) {
                final nextStep = goal.steps
                    .where((s) => !s.isBreak && !s.completed)
                    .firstOrNull;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: MicroPlanCard(
                    subject: goal.subject,
                    topic: goal.title,
                    totalMinutes: goal.targetMinutes,
                    steps: goal.steps,
                    onStepTap: (step) => _handleStepTap(goal, step),
                    trailingAction: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      onSelected: (action) {
                        if (action == 'edit') {
                          _openGoalEditor(existing: goal);
                        } else if (action == 'reset') {
                          c.resetGoalSteps(goal);
                        } else if (action == 'delete') {
                          c.deleteGoal(goal.id);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Chỉnh sửa'),
                        ),
                        if (goal.steps.any((s) => s.completed))
                          const PopupMenuItem(
                            value: 'reset',
                            child: Text('Đặt lại các chặng'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Xóa'),
                        ),
                      ],
                    ),
                    footer: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Chạm chặng khi xong · ${goal.completedStudyStepsCount}/${goal.totalStudyStepsCount} nhiệm vụ',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        if (nextStep != null)
                          FilledButton.tonalIcon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FocusSessionScreen(
                                    controller: c,
                                    initialGoal: goal,
                                    initialMinutes: nextStep.durationMinutes,
                                    initialTitle:
                                        'Chặng ${nextStep.index}: ${nextStep.title}',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.play_arrow_rounded, size: 17),
                            label: Text('Học chặng ${nextStep.index}'),
                          ),
                      ],
                    ),
                  ),
                );
              }

              final progress =
                  (minutesToday / goal.targetMinutes).clamp(0.0, 1.0);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isDoneToday
                          ? p.emerald.withValues(alpha: 0.6)
                          : p.border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  goal.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${goal.subject} · ${ThetaDateUtils.formatMinutes(goal.targetMinutes)}/ngày',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (action) {
                              if (action == 'edit') {
                                _openGoalEditor(existing: goal);
                              } else if (action == 'delete') {
                                c.deleteGoal(goal.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Chỉnh sửa'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Xóa'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: isDoneToday ? 1.0 : progress,
                          minHeight: 7,
                          backgroundColor: p.surfaceElevated,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isDoneToday
                                  ? 'Đã hoàn thành hôm nay'
                                  : '$minutesToday / ${goal.targetMinutes} phút hôm nay',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDoneToday ? p.emerald : p.textSecondary,
                              ),
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FocusSessionScreen(
                                    controller: c,
                                    initialGoal: goal,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.play_arrow_rounded, size: 17),
                            label: const Text('Bắt đầu'),
                          ),
                          if (!isDoneToday) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Đánh dấu hoàn thành hôm nay',
                              onPressed: () async {
                                final pts = await c.markGoalCompletedToday(goal);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Đã hoàn thành "${goal.title}" (+$pts điểm).',
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(
                                Icons.check_circle_outline_rounded,
                                color: p.emerald,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 8),
          InkWell(
            onTap: () => setState(() => _showCycleModel = !_showCycleModel),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.account_tree_outlined,
                    size: 18,
                    color: p.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mô hình chia nhỏ mục tiêu MindFlow',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  Icon(
                    _showCycleModel
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: p.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_showCycleModel) ...[
            const SizedBox(height: 8),
            const MindFlowCycleCard(),
          ],
        ],
      ),
    );
  }
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({
    required this.controller,
    this.existing,
    this.initialMinutes,
    this.initialTitle,
    this.initialSubject,
    required this.source,
    this.conversionRatio,
  });

  final ThetaController controller;
  final LearningGoal? existing;
  final int? initialMinutes;
  final String? initialTitle;
  final String? initialSubject;
  final GoalSource source;
  final double? conversionRatio;

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _subjectCtrl;
  late int _targetMinutes;
  late List<int> _selectedDays;
  late GoalStatus _status;
  late String _preferredTime;
  late bool _splitMicroTasks;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(
      text: e?.title ?? widget.initialTitle ?? '',
    );
    _subjectCtrl = TextEditingController(
      text: e?.subject ?? widget.initialSubject ?? 'Toán',
    );
    _targetMinutes = e?.targetMinutes ?? widget.initialMinutes ?? 60;
    _selectedDays = List<int>.from(e?.scheduleDays ?? [1, 2, 3, 4, 5, 6, 7]);
    _status = e?.status ?? GoalStatus.active;
    _preferredTime = e?.preferredTime ?? '19:00';
    _splitMicroTasks = e == null || e.steps.isNotEmpty;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final existing = widget.existing;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              existing == null ? 'Tạo mục tiêu học tập' : 'Chỉnh sửa mục tiêu',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Chủ đề / Nội dung học',
                hintText: 'Ví dụ: Nguyên hàm, Đọc hiểu IELTS...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _subjectCtrl,
              decoration: const InputDecoration(
                labelText: 'Môn học',
                hintText: 'Ví dụ: Toán, Tiếng Anh, Lập trình...',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Thời lượng mục tiêu/ngày',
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
              min: 10,
              max: 180,
              divisions: 34,
              label: '$_targetMinutes phút',
              onChanged: (v) => setState(() => _targetMinutes = v.round()),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _splitMicroTasks,
              onChanged: (v) => setState(() => _splitMicroTasks = v),
              title: const Text(
                'Chia nhỏ thành chặng 5 phút (+10 điểm/chặng)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Tự động chia thời lượng thành các nhiệm vụ nhỏ kèm giờ giải lao.',
                style: TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ngày áp dụng trong tuần',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (var day = 1; day <= 7; day++)
                  FilterChip(
                    label: Text(day == 7 ? 'CN' : 'T${day + 1}'),
                    selected: _selectedDays.contains(day),
                    onSelected: (sel) => setState(() {
                      if (sel) {
                        if (!_selectedDays.contains(day)) {
                          _selectedDays.add(day);
                        }
                      } else if (_selectedDays.length > 1) {
                        _selectedDays.remove(day);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final parts = _preferredTime.split(':');
                final initHour = int.tryParse(parts.first) ?? 19;
                final initMin =
                    int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: initHour, minute: initMin),
                );
                if (picked != null && mounted) {
                  setState(() {
                    _preferredTime =
                        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  });
                }
              },
              icon: const Icon(Icons.schedule_rounded, size: 18),
              label: Text('Giờ bắt đầu & nhắc: $_preferredTime'),
            ),
            if (existing != null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<GoalStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Trạng thái'),
                items: GoalStatus.values
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                final title = _titleCtrl.text.trim().isEmpty
                    ? 'Nguyên hàm'
                    : _titleCtrl.text.trim();
                final subject = _subjectCtrl.text.trim().isEmpty
                    ? 'Toán'
                    : _subjectCtrl.text.trim();
                _selectedDays.sort();
                final id = existing?.id ??
                    'goal_${DateTime.now().microsecondsSinceEpoch}';

                final timeParts = _preferredTime.split(':');
                final sh = int.tryParse(timeParts.first) ?? 19;
                final sm =
                    int.tryParse(timeParts.length > 1 ? timeParts[1] : '0') ??
                        0;

                final steps = !_splitMicroTasks
                    ? const <LearningStep>[]
                    : (existing != null &&
                            existing.steps.isNotEmpty &&
                            existing.targetMinutes == _targetMinutes &&
                            existing.preferredTime == _preferredTime)
                        ? existing.steps
                        : widget.controller.goalPlanner.generateMicroPlan(
                            topic: title,
                            subject: subject,
                            totalMinutes: _targetMinutes,
                            startHour: sh,
                            startMinute: sm,
                            idPrefix: id,
                          );

                Navigator.pop(
                  context,
                  LearningGoal(
                    id: id,
                    title: title,
                    subject: subject,
                    targetMinutes: _targetMinutes,
                    scheduleDays: _selectedDays,
                    source: existing?.source ?? widget.source,
                    status: _status,
                    createdAt: existing?.createdAt ?? DateTime.now(),
                    preferredTime: _preferredTime,
                    conversionRatio:
                        existing?.conversionRatio ?? widget.conversionRatio,
                    steps: steps,
                  ),
                );
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text('Lưu mục tiêu'),
            ),
          ],
        ),
      ),
    );
  }
}
