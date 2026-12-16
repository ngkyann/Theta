import 'package:flutter/material.dart';

import '../models/installed_app.dart';
import '../models/tracked_app.dart';
import '../theme/app_theme.dart';

class AppRuleResult {
  const AppRuleResult({
    required this.category,
    required this.isTracked,
    required this.rule,
    required this.removeRule,
  });

  final AppCategory category;
  final bool isTracked;
  final AppLimitRule? rule;
  final bool removeRule;
}

class AppRuleScreen extends StatefulWidget {
  const AppRuleScreen({
    super.key,
    required this.app,
    required this.initialCategory,
    required this.initialTracked,
    this.initialRule,
    required this.supportsBackgroundMonitor,
  });

  final InstalledApp app;
  final AppCategory initialCategory;
  final bool initialTracked;
  final AppLimitRule? initialRule;
  final bool supportsBackgroundMonitor;

  @override
  State<AppRuleScreen> createState() => _AppRuleScreenState();
}

class _AppRuleScreenState extends State<AppRuleScreen> {
  late AppCategory _category;
  late bool _isTracked;
  late bool _enableRule;
  late AppRuleMode _mode;
  late TimeOfDay _time;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _isTracked = widget.initialTracked;
    _enableRule = widget.initialRule != null || true;
    _mode = widget.initialRule?.mode ?? AppRuleMode.untilTime;
    final rawValue = widget.initialRule?.value ?? '22:00';
    final parts = rawValue.split(':');
    _time = TimeOfDay(
      hour: (int.tryParse(parts[0]) ?? 22).clamp(0, 23),
      minute: (int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0).clamp(0, 59),
    );
  }

  String get _formattedTime =>
      '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: _mode == AppRuleMode.untilTime
          ? 'Chọn giờ giới hạn'
          : 'Chọn tổng thời lượng/ngày',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Widget _appIcon(BuildContext context) {
    final p = context.palette;
    final icon = widget.app.icon;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: icon == null || icon.isEmpty
          ? Container(
              width: 52,
              height: 52,
              color: p.surfaceElevated,
              child: Icon(_category.icon, color: p.emerald),
            )
          : Image.memory(icon, width: 52, height: 52, fit: BoxFit.cover),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isUntil = _mode == AppRuleMode.untilTime;
    return Scaffold(
      appBar: AppBar(title: const Text('Cấu hình ứng dụng')),
      body: ResponsiveContainer(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  _appIcon(context),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.app.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.app.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _Label('DANH MỤC & THEO DÕI'),
            const SizedBox(height: 10),
            Material(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isTracked,
                      onChanged: (v) => setState(() => _isTracked = v),
                      title: const Text(
                        'Tính vào thói quen giải trí',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Đưa vào thống kê 7 ngày & gợi ý chuyển đổi mục tiêu học tập.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const Divider(height: 20),
                    Text(
                      'Phân loại ứng dụng',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppCategory.values
                          .map(
                            (cat) => ChoiceChip(
                              avatar: Icon(cat.icon, size: 16),
                              label: Text(cat.label),
                              selected: _category == cat,
                              onSelected: (_) => setState(() => _category = cat),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const _Label('QUY TẮC NHẮC NHỞ'),
            const SizedBox(height: 10),
            Material(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _enableRule,
                      onChanged: (v) => setState(() => _enableRule = v),
                      title: const Text(
                        'Bật lời nhắc giới hạn',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (_enableRule) ...[
                      const SizedBox(height: 10),
                      SegmentedButton<AppRuleMode>(
                        segments: const [
                          ButtonSegment(
                            value: AppRuleMode.untilTime,
                            label: Text('Đến giờ'),
                            icon: Icon(Icons.schedule_rounded),
                          ),
                          ButtonSegment(
                            value: AppRuleMode.dailyDuration,
                            label: Text('Theo thời lượng'),
                            icon: Icon(Icons.timer_outlined),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (v) =>
                            setState(() => _mode = v.first),
                        showSelectedIcon: false,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          isUntil
                              ? (widget.supportsBackgroundMonitor
                                  ? 'Theta sẽ nhắc khi đến $_formattedTime nếu ứng dụng vẫn đang được mở.'
                                  : 'Theta sẽ lên lịch thông báo lúc $_formattedTime để nhắc bạn chuyển sang nghỉ ngơi hoặc học tập.')
                              : 'Theta cộng dồn thời gian sử dụng trong ngày và nhắc khi đạt $_formattedTime (giờ:phút).',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Material(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          onTap: _pickTime,
                          borderRadius: BorderRadius.circular(18),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                Text(
                                  _formattedTime,
                                  style: TextStyle(
                                    fontSize: 44,
                                    fontWeight: FontWeight.w800,
                                    color: p.emerald,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isUntil
                                      ? 'HH:mm · Giờ trong ngày (chạm để sửa)'
                                      : 'HH:mm · Tổng thời lượng trong ngày (chạm để sửa)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(
                  context,
                  AppRuleResult(
                    category: _category,
                    isTracked: _isTracked,
                    rule: _enableRule
                        ? AppLimitRule(mode: _mode, value: _formattedTime)
                        : null,
                    removeRule: !_enableRule,
                  ),
                );
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('Lưu cấu hình'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            if (widget.initialRule != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(
                    context,
                    AppRuleResult(
                      category: _category,
                      isTracked: _isTracked,
                      rule: null,
                      removeRule: true,
                    ),
                  );
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Xóa quy tắc giới hạn'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: context.palette.textSecondary,
        ),
      );
}
