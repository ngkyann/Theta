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
  Future<void> _openGoalEditor({LearningGoal? existing}) async {
    final saved = await showModalBottomSheet<LearningGoal>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _GoalEditorSheet(
        controller: widget.controller,
        existing: existing,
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

  Future<void> _createQuickGoal() async {
    final c = widget.controller;
    final created = await c.createQuickGoalFromEntertainment();
    if (!mounted) return;
    if (created == null) {
      final ent = c.analytics.todayEntertainmentMinutes;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Hôm nay mới giải trí $ent phút. Cần ít nhất 100 phút giải trí để tạo nhanh.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã tạo nhanh "${created.title}".',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = widget.controller;
    final todayKey = c.todayKey;
    final completedIds = c.todayProgress.completedGoalIds.toSet();
    final quickMinutes = (c.analytics.todayEntertainmentMinutes * 0.10).round();

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        children: [
          // Create Goal + Quick Create (10% entertainment, min 10m)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: () => _openGoalEditor(),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Tạo mục tiêu học tập'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _createQuickGoal,
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: Text(
                    quickMinutes >= 10
                        ? 'Tạo nhanh ($quickMinutes phút)'
                        : 'Tạo nhanh',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          const Text(
            'Mục tiêu của bạn',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),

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
                    size: 38,
                    color: p.textMuted,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Chưa có mục tiêu học tập',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hoàn thành 1 mục tiêu mỗi ngày để giữ chuỗi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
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

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _GoalCard(
                  goal: goal,
                  minutesToday: minutesToday,
                  isDoneToday: isDoneToday,
                  onEdit: () => _openGoalEditor(existing: goal),
                  onReset: () => c.resetGoalSteps(goal),
                  onDelete: () => c.deleteGoal(goal.id),
                  onToggleSubTask: (id) => c.toggleGoalSubTask(goal, id),
                  onStepTap: (step) => _handleStepTap(goal, step),
                  onOpenFocus: () {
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
                  onMarkDone: isDoneToday
                      ? null
                      : () async {
                          final pts = await c.markGoalCompletedToday(goal);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                pts > 0
                                    ? 'Hoàn thành "${goal.title}" (+$pts điểm).'
                                    : 'Đã hoàn thành "${goal.title}".',
                              ),
                            ),
                          );
                        },
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.minutesToday,
    required this.isDoneToday,
    required this.onEdit,
    required this.onReset,
    required this.onDelete,
    required this.onToggleSubTask,
    required this.onStepTap,
    required this.onOpenFocus,
    required this.onMarkDone,
  });

  final LearningGoal goal;
  final int minutesToday;
  final bool isDoneToday;
  final VoidCallback onEdit;
  final VoidCallback onReset;
  final VoidCallback onDelete;
  final ValueChanged<String> onToggleSubTask;
  final ValueChanged<LearningStep> onStepTap;
  final VoidCallback onOpenFocus;
  final VoidCallback? onMarkDone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final progress = (minutesToday / goal.targetMinutes).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDoneToday ? p.emerald.withValues(alpha: 0.6) : p.border,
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
                      [
                        goal.subject,
                        ThetaDateUtils.formatMinutes(goal.targetMinutes),
                        if (goal.ratioPattern.isNotEmpty)
                          'Tỉ lệ ${goal.ratioPattern}',
                        if (goal.preferredTime != null)
                          'Giờ học ${goal.preferredTime}',
                      ].join(' · '),
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') onEdit();
                  if (action == 'reset') onReset();
                  if (action == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                  if (goal.steps.any((s) => s.completed) ||
                      goal.subTasks.any((t) => t.completed))
                    const PopupMenuItem(
                      value: 'reset',
                      child: Text('Đặt lại tiến độ'),
                    ),
                  const PopupMenuItem(value: 'delete', child: Text('Xóa')),
                ],
              ),
            ],
          ),

          if (goal.subTasks.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...goal.subTasks.map(
              (sub) => InkWell(
                onTap: () => onToggleSubTask(sub.id),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        sub.completed
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 20,
                        color: sub.completed ? p.emerald : p.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sub.title,
                          style: TextStyle(
                            fontSize: 13,
                            decoration: sub.completed
                                ? TextDecoration.lineThrough
                                : null,
                            color:
                                sub.completed ? p.textSecondary : p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          if (goal.steps.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: goal.steps.map((step) {
                return ActionChip(
                  onPressed: step.completed ? null : () => onStepTap(step),
                  avatar: Icon(
                    step.completed
                        ? Icons.check_circle_rounded
                        : (step.isBreak
                            ? Icons.coffee_outlined
                            : Icons.play_circle_outline_rounded),
                    size: 16,
                    color: step.completed
                        ? p.emerald
                        : (step.isBreak ? p.amber : p.sky),
                  ),
                  label: Text(
                    step.isBreak
                        ? 'Nghỉ ${step.durationMinutes}p'
                        : 'Học ${step.durationMinutes}p',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: isDoneToday ? 1.0 : progress,
              minHeight: 6,
              color: p.emerald,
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
                onPressed: onOpenFocus,
                icon: const Icon(Icons.schedule_outlined, size: 17),
                label: const Text('Giờ học'),
              ),
              if (!isDoneToday && onMarkDone != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Hoàn thành hôm nay',
                  onPressed: onMarkDone,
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
    );
  }
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({
    required this.controller,
    this.existing,
  });

  final ThetaController controller;
  final LearningGoal? existing;

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  static const _ratioPresets = ['4/2/4', '5/1/4', '3/2/5', '8/2', '10'];

  late final TextEditingController _titleCtrl;
  late final TextEditingController _subjectCtrl;
  late final TextEditingController _subTaskCtrl;
  late final TextEditingController _customRatioCtrl;

  late int _targetMinutes;
  late List<int> _selectedDays;
  late GoalStatus _status;
  late String _studyTime;
  late String _ratioPattern;
  late List<LearningSubTask> _subTasks;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _subjectCtrl = TextEditingController(text: e?.subject ?? 'Toán');
    _subTaskCtrl = TextEditingController();
    _ratioPattern = e?.ratioPattern ?? '4/2/4';
    _customRatioCtrl = TextEditingController(
      text: _ratioPresets.contains(_ratioPattern) ? '' : _ratioPattern,
    );
    _targetMinutes = (e?.targetMinutes ?? 50).clamp(10, 180);
    _selectedDays = List<int>.from(e?.scheduleDays ?? [1, 2, 3, 4, 5, 6, 7]);
    _status = e?.status ?? GoalStatus.active;
    _studyTime = e?.preferredTime ?? '19:00';
    _subTasks = List<LearningSubTask>.from(e?.subTasks ?? const []);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subjectCtrl.dispose();
    _subTaskCtrl.dispose();
    _customRatioCtrl.dispose();
    super.dispose();
  }

  List<int> _parseRatioParts(String pattern) {
    final parts = pattern
        .split('/')
        .map((s) => int.tryParse(s.trim()) ?? 0)
        .where((n) => n > 0)
        .toList();
    return parts.isEmpty ? const [4, 2, 4] : parts;
  }

  String _previewRatioBreakdown(List<int> parts) {
    final sum = parts.fold<int>(0, (a, b) => a + b);
    if (sum <= 0) return '';
    final labels = <String>[];
    var allocated = 0;
    for (var i = 0; i < parts.length; i++) {
      final mins = i == parts.length - 1
          ? (_targetMinutes - allocated).clamp(1, _targetMinutes)
          : ((_targetMinutes * parts[i]) / sum).round().clamp(1, _targetMinutes);
      allocated += mins;
      labels.add(i.isOdd ? 'Nghỉ ${mins}p' : 'Học ${mins}p');
    }
    return labels.join(' → ');
  }

  void _addSubTask() {
    final txt = _subTaskCtrl.text.trim();
    if (txt.isEmpty) return;
    setState(() {
      _subTasks.add(
        LearningSubTask(
          id: 'sub_${DateTime.now().microsecondsSinceEpoch}',
          title: txt,
        ),
      );
      _subTaskCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final existing = widget.existing;
    final activeRatio = _customRatioCtrl.text.trim().isNotEmpty
        ? _customRatioCtrl.text.trim()
        : _ratioPattern;
    final parts = _parseRatioParts(activeRatio);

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
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Chủ đề / Nội dung học',
                hintText: 'Ví dụ: Nguyên hàm, Từ vựng IELTS...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _subjectCtrl,
              decoration: const InputDecoration(
                labelText: 'Môn học',
                hintText: 'Ví dụ: Toán, Tiếng Anh...',
              ),
            ),
            const SizedBox(height: 16),

            // Sub-tasks builder
            const Text(
              'Mục con cần hoàn thành (tùy chọn)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subTaskCtrl,
                    onSubmitted: (_) => _addSubTask(),
                    decoration: const InputDecoration(
                      hintText: 'Thêm mục con để tick...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: _addSubTask,
                  child: const Text('Thêm'),
                ),
              ],
            ),
            if (_subTasks.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _subTasks
                    .map(
                      (sub) => InputChip(
                        label: Text(sub.title),
                        onDeleted: () => setState(
                          () => _subTasks.removeWhere((t) => t.id == sub.id),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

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
              min: 10,
              max: 180,
              divisions: 34,
              label: '$_targetMinutes phút',
              onChanged: (v) => setState(() => _targetMinutes = v.round()),
            ),

            const SizedBox(height: 8),
            const Text(
              'Tỉ lệ chia chặng (Học / Nghỉ / Học · mỗi phần 10%)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _ratioPresets.map((preset) {
                final selected =
                    _ratioPattern == preset && _customRatioCtrl.text.isEmpty;
                return ChoiceChip(
                  label: Text(preset),
                  selected: selected,
                  onSelected: (_) => setState(() {
                    _ratioPattern = preset;
                    _customRatioCtrl.clear();
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _customRatioCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Tỉ lệ khác (tùy chọn)',
                hintText: 'Ví dụ: 3/1/3/1/2 hoặc 6/1/3',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _previewRatioBreakdown(parts),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.emerald,
              ),
            ),

            const SizedBox(height: 14),
            const Text(
              'Ngày áp dụng',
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
                final partsTime = _studyTime.split(':');
                final initHour = int.tryParse(partsTime.first) ?? 19;
                final initMin =
                    int.tryParse(partsTime.length > 1 ? partsTime[1] : '0') ?? 0;
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: initHour, minute: initMin),
                );
                if (picked != null && mounted) {
                  setState(() {
                    _studyTime =
                        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  });
                }
              },
              icon: const Icon(Icons.schedule_rounded, size: 18),
              label: Text('Giờ học: $_studyTime'),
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
                    ? 'Mục tiêu học tập'
                    : _titleCtrl.text.trim();
                final subject = _subjectCtrl.text.trim().isEmpty
                    ? 'Tự học'
                    : _subjectCtrl.text.trim();
                _selectedDays.sort();
                final id = existing?.id ??
                    'goal_${DateTime.now().microsecondsSinceEpoch}';

                final timeParts = _studyTime.split(':');
                final sh = int.tryParse(timeParts.first) ?? 19;
                final sm =
                    int.tryParse(timeParts.length > 1 ? timeParts[1] : '0') ??
                        0;

                final patternUsed = _customRatioCtrl.text.trim().isNotEmpty
                    ? _customRatioCtrl.text.trim()
                    : _ratioPattern;
                final parsedParts = _parseRatioParts(patternUsed);

                final steps = widget.controller.goalPlanner.generateRatioPlan(
                  topic: title,
                  subject: subject,
                  totalMinutes: _targetMinutes,
                  ratioParts: parsedParts,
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
                    source: existing?.source ?? GoalSource.manual,
                    status: _status,
                    createdAt: existing?.createdAt ?? DateTime.now(),
                    preferredTime: _studyTime,
                    steps: steps,
                    subTasks: _subTasks,
                    ratioPattern: patternUsed,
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
