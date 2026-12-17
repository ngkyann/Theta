import 'package:flutter/material.dart';

import '../domain/date_utils.dart';
import '../models/installed_app.dart';
import '../models/tracked_app.dart';
import '../state/theta_controller.dart';
import '../theme/app_theme.dart';
import 'app_rule_screen.dart';
import 'usage_permission_guide_screen.dart';

class HabitsTab extends StatefulWidget {
  const HabitsTab({super.key, required this.controller});

  final ThetaController controller;

  @override
  State<HabitsTab> createState() => _HabitsTabState();
}

class _HabitsTabState extends State<HabitsTab> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _onlyWithRule = false;
  AppCategory? _categoryFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAppRule(InstalledApp app) async {
    final tracked = widget.controller.trackedApps[app.packageName];
    final initialCategory = tracked?.category ??
        AppCategory.suggestFor(name: app.name, packageName: app.packageName);

    final result = await Navigator.push<AppRuleResult>(
      context,
      MaterialPageRoute(
        builder: (_) => AppRuleScreen(
          app: app,
          initialCategory: initialCategory,
          initialTracked: tracked?.isTracked ?? true,
          initialRule: tracked?.rule,
          supportsBackgroundMonitor:
              widget.controller.capabilities.supportsForegroundTracking,
        ),
      ),
    );
    if (result == null || !mounted) return;

    await widget.controller.saveAppConfiguration(
      app: app,
      category: result.category,
      isTracked: result.isTracked,
      rule: result.removeRule ? null : result.rule,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.rule == null
              ? 'Đã cập nhật ${app.name}.'
              : 'Đã lưu giới hạn cho ${app.name} (${result.rule!.mode.label}: ${result.rule!.value}).',
        ),
      ),
    );
  }

  Future<void> _showQuickLogDialog(InstalledApp app) async {
    final logged = await showDialog<int>(
      context: context,
      builder: (_) => _QuickLogDialog(appName: app.name),
    );
    if (logged == null || logged <= 0 || !mounted) return;
    await widget.controller.logEntertainmentUsage(app: app, minutes: logged);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã ghi nhận +$logged phút cho ${app.name}.')),
    );
  }

  Future<void> _showAddCustomAppDialog() async {
    final result = await showDialog<({String name, AppCategory category})>(
      context: context,
      builder: (_) => const _AddCustomAppDialog(),
    );
    if (result != null && result.name.isNotEmpty && mounted) {
      await widget.controller.addCustomTrackedApp(
        name: result.name,
        category: result.category,
      );
    }
  }

  void _showPlatformInfo() {
    final caps = widget.controller.capabilities;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.shield_outlined, color: ctx.palette.emerald),
        title: Text('Minh bạch theo dõi (${caps.platformName.toUpperCase()})'),
        content: Text(
          '${caps.trackingTransparencySummary}\n\nLưu ý: Theta nhắc nhở thói quen và thống kê thời gian; hiện tại Theta không chặn cứng ứng dụng khác.',
          style: const TextStyle(height: 1.45, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = widget.controller;
    final apps = c.installedApps;
    final todayKey = c.todayKey;
    final report = c.analytics;

    final todayMinutesByPkg = <String, int>{};
    for (final row in c.usageRecords) {
      if (row.dateKey == todayKey) {
        todayMinutesByPkg[row.packageName] =
            (todayMinutesByPkg[row.packageName] ?? 0) + row.totalMinutes;
      }
    }

    final visible = apps.where((app) {
      final tracked = c.trackedApps[app.packageName];
      if (_onlyWithRule && tracked?.rule == null) return false;
      final cat = tracked?.category ??
          AppCategory.suggestFor(name: app.name, packageName: app.packageName);
      if (_categoryFilter != null && cat != _categoryFilter) return false;
      final q = _query.trim().toLowerCase();
      return q.isEmpty ||
          app.name.toLowerCase().contains(q) ||
          app.packageName.toLowerCase().contains(q);
    }).toList();

    visible.sort((a, b) {
      final ra = c.trackedApps[a.packageName];
      final rb = c.trackedApps[b.packageName];
      final catA = ra?.category ??
          AppCategory.suggestFor(name: a.name, packageName: a.packageName);
      final catB = rb?.category ??
          AppCategory.suggestFor(name: b.name, packageName: b.packageName);
      final isEntA = ra?.isTracked == true || catA != AppCategory.other;
      final isEntB = rb?.isTracked == true || catB != AppCategory.other;
      final scoreA = (ra?.rule != null ? 4 : 0) + (isEntA ? 2 : 0);
      final scoreB = (rb?.rule != null ? 4 : 0) + (isEntB ? 2 : 0);
      if (scoreA != scoreB) return scoreB.compareTo(scoreA);
      final minsA = todayMinutesByPkg[a.packageName] ?? 0;
      final minsB = todayMinutesByPkg[b.packageName] ?? 0;
      if (minsA != minsB) return minsB.compareTo(minsA);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    final configuredCount =
        c.trackedApps.values.where((t) => t.rule != null).length;

    return RefreshIndicator(
      onRefresh: () => c.refreshPlatformState(reloadApps: true),
      child: ResponsiveContainer(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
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
                          const Expanded(
                            child: Text(
                              'Theo dõi thói quen giải trí',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Minh bạch quyền theo dõi',
                            onPressed: _showPlatformInfo,
                            icon: const Icon(Icons.info_outline_rounded, size: 20),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.emeraldSoftBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$configuredCount quy tắc',
                              style: TextStyle(
                                color: p.emerald,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _HabitSummaryColumn(
                              label: 'Giờ học hôm nay',
                              value: ThetaDateUtils.formatMinutes(
                                report.todayStudyMinutes,
                              ),
                              peakLabel: report.studyPeakHour == null
                                  ? 'Cao điểm học: Chưa có'
                                  : 'Cao điểm học: ${report.studyPeakHour.toString().padLeft(2, '0')}:00–${((report.studyPeakHour! + 1) % 24).toString().padLeft(2, '0')}:00',
                              accent: p.emerald,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _HabitSummaryColumn(
                              label: 'Giải trí hôm nay',
                              value: ThetaDateUtils.formatMinutes(
                                report.todayEntertainmentMinutes,
                              ),
                              peakLabel: report.peakHour == null
                                  ? 'Cao điểm giải trí: Chưa có'
                                  : 'Cao điểm giải trí: ${report.peakHour.toString().padLeft(2, '0')}:00–${((report.peakHour! + 1) % 24).toString().padLeft(2, '0')}:00',
                              accent: p.amber,
                            ),
                          ),
                        ],
                      ),
                      if (c.capabilities.isAndroid) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Ứng dụng đã tải về (${apps.length})',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                      if (c.capabilities.isAndroid && !c.usageGranted) ...[
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    UsagePermissionGuideScreen(controller: c),
                              ),
                            );
                          },
                          icon: const Icon(Icons.security_rounded, size: 18),
                          label: const Text('Hướng dẫn bật Usage Access (3 bước)'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Tìm ứng dụng theo tên...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Tất cả'),
                        selected: _categoryFilter == null && !_onlyWithRule,
                        onSelected: (_) => setState(() {
                          _categoryFilter = null;
                          _onlyWithRule = false;
                        }),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Có quy tắc'),
                        selected: _onlyWithRule,
                        onSelected: (v) => setState(() => _onlyWithRule = v),
                      ),
                    ),
                    ...AppCategory.values.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(cat.label),
                          selected: _categoryFilter == cat,
                          onSelected: (_) => setState(
                            () => _categoryFilter =
                                _categoryFilter == cat ? null : cat,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 16, 8),
                child: Row(
                  children: [
                    Text(
                      'Ứng dụng (${visible.length})',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _showAddCustomAppDialog,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Thêm'),
                    ),
                  ],
                ),
              ),
            ),
            if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Không có ứng dụng khớp bộ lọc.',
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                sliver: SliverList.separated(
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final app = visible[index];
                    final tracked = c.trackedApps[app.packageName];
                    final category = tracked?.category ??
                        AppCategory.suggestFor(
                          name: app.name,
                          packageName: app.packageName,
                        );
                    final todayMins = todayMinutesByPkg[app.packageName] ?? 0;

                    return _HabitAppTile(
                      app: app,
                      category: category,
                      tracked: tracked,
                      todayMinutes: todayMins,
                      onConfigure: () => _openAppRule(app),
                      onQuickLog: () => _showQuickLogDialog(app),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HabitSummaryColumn extends StatelessWidget {
  const _HabitSummaryColumn({
    required this.label,
    required this.value,
    required this.peakLabel,
    required this.accent,
  });

  final String label;
  final String value;
  final String peakLabel;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: p.textSecondary),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            peakLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.textMuted),
          ),
        ],
      ),
    );
  }
}

class _HabitAppTile extends StatelessWidget {
  const _HabitAppTile({
    required this.app,
    required this.category,
    required this.tracked,
    required this.todayMinutes,
    required this.onConfigure,
    required this.onQuickLog,
  });

  final InstalledApp app;
  final AppCategory category;
  final TrackedApp? tracked;
  final int todayMinutes;
  final VoidCallback onConfigure;
  final VoidCallback onQuickLog;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rule = tracked?.rule;
    final iconBytes = app.icon;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onConfigure,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: rule != null ? p.emerald.withValues(alpha: 0.45) : p.border,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: iconBytes == null || iconBytes.isEmpty
                    ? Container(
                        width: 44,
                        height: 44,
                        color: p.surfaceElevated,
                        child: Icon(
                          category.icon,
                          color: p.emerald,
                          size: 22,
                        ),
                      )
                    : Image.memory(
                        iconBytes,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        category.label,
                        if (todayMinutes > 0)
                          'Hôm nay ${ThetaDateUtils.formatMinutes(todayMinutes)}',
                      ].join(' · '),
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
              if (rule != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.emeraldSoftBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    rule.value,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.emerald,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              IconButton(
                tooltip: 'Ghi nhận thời gian',
                onPressed: onQuickLog,
                icon: Icon(Icons.add_chart_rounded, size: 20, color: p.sky),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickLogDialog extends StatefulWidget {
  const _QuickLogDialog({required this.appName});
  final String appName;

  @override
  State<_QuickLogDialog> createState() => _QuickLogDialogState();
}

class _QuickLogDialogState extends State<_QuickLogDialog> {
  int _selectedMinutes = 30;
  final _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Ghi nhận thời gian · ${widget.appName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chọn số phút bạn vừa sử dụng để cập nhật thống kê và baseline cá nhân:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [10, 15, 30, 45, 60]
                  .map(
                    (m) => ChoiceChip(
                      label: Text('+$m phút'),
                      selected:
                          _selectedMinutes == m && _customController.text.isEmpty,
                      onSelected: (_) => setState(() {
                        _selectedMinutes = m;
                        _customController.clear();
                      }),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _customController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Hoặc nhập số phút khác',
                hintText: 'Ví dụ: 20',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final custom = int.tryParse(_customController.text.trim());
              Navigator.pop(
                context,
                (custom != null && custom > 0) ? custom : _selectedMinutes,
              );
            },
            child: const Text('Ghi nhận'),
          ),
        ],
      );
}

class _AddCustomAppDialog extends StatefulWidget {
  const _AddCustomAppDialog();

  @override
  State<_AddCustomAppDialog> createState() => _AddCustomAppDialogState();
}

class _AddCustomAppDialogState extends State<_AddCustomAppDialog> {
  final _nameController = TextEditingController();
  AppCategory _category = AppCategory.shortVideo;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Thêm ứng dụng / thói quen'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Tên ứng dụng hoặc nền tảng',
                hintText: 'Ví dụ: TikTok, YouTube Shorts, Game...',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Danh mục',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppCategory.values
                  .map(
                    (c) => ChoiceChip(
                      label: Text(c.label),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final name = _nameController.text.trim();
              if (name.isNotEmpty) {
                Navigator.pop(context, (name: name, category: _category));
              }
            },
            child: const Text('Thêm'),
          ),
        ],
      );
}
