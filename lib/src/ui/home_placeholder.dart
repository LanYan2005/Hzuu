import 'package:flutter/material.dart';

import '../model/timetable_data.dart';
import '../session/timetable_session.dart';
import 'empty_rooms_page.dart';
import 'exams_page.dart';
import 'grades_page.dart';
import 'notices_page.dart';
import 'theme/campus_theme.dart';
import 'theme_picker_sheet.dart';
import 'timetable_helpers.dart';
import 'timetable_page.dart';

/// 对齐原生 [HomeScreen]：顶栏 + 今日卡片 + 2 列服务磁贴 + 近期提醒。
class HomePlaceholder extends StatefulWidget {
  const HomePlaceholder({
    super.key,
    required this.session,
    required this.onSignOut,
  });

  final TimetableSession session;
  final VoidCallback onSignOut;

  @override
  State<HomePlaceholder> createState() => _HomePlaceholderState();
}

class _HomePlaceholderState extends State<HomePlaceholder> {
  TimetableWeek? _week;
  int? _noticeTotal;
  String? _gradeHint;
  String? _examHint;
  String? _nextExamTitle;
  String? _nextExamBody;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final session = widget.session;
    try {
      final week = await session.fetchWeek(session.referenceWeek);
      if (!mounted) return;
      setState(() => _week = week);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '课表摘要加载失败');
    }

    try {
      final notices = await session.fetchNotices(page: 1, pageSize: 1);
      if (!mounted) return;
      setState(() => _noticeTotal = notices.total);
    } catch (_) {}

    try {
      final grades = await session.fetchGrades(previousYear: false);
      if (!mounted) return;
      setState(() {
        if (grades.items.isEmpty) {
          _gradeHint = '本学期暂未出分';
        } else if (grades.averageScore != null) {
          _gradeHint =
              '已出 ${grades.scored.length} 门 · 均分 ${grades.averageScore!.toStringAsFixed(0)}';
        } else {
          _gradeHint = '已出 ${grades.items.length} 门';
        }
      });
    } catch (_) {}

    try {
      final exams = await session.fetchExams(previousYear: false);
      if (!mounted) return;
      final upcoming = exams.upcoming();
      setState(() {
        if (exams.items.isEmpty) {
          _examHint = '本学期暂未发布';
        } else if (upcoming.isNotEmpty) {
          _examHint = '近期 ${upcoming.length} 场';
        } else {
          _examHint = '共 ${exams.items.length} 场';
        }
        final next = upcoming.isNotEmpty ? upcoming.first : null;
        if (next != null) {
          _nextExamTitle = '${next.courseName} · 考试';
          _nextExamBody = [
            next.rawTime,
            next.place,
          ].where((e) => e.isNotEmpty).join(' · ');
        } else {
          _nextExamTitle = null;
          _nextExamBody = null;
        }
      });
    } catch (_) {}

    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final session = widget.session;
    final today = todayLessonsOf(_week);
    final next = upcomingLesson(today);
    final weekLessonCount = _week == null
        ? 0
        : List.generate(7, (i) => _week!.lessonsAt(i).length)
            .fold<int>(0, (a, b) => a + b);
    final badge = (_week?.className?.trim().isNotEmpty ?? false)
        ? _week!.className!.trim()
        : ((_week?.studentName?.trim().isNotEmpty ?? false)
            ? _week!.studentName!.trim()
            : '已登录');

    final tiles = <_ServiceTile>[
      _ServiceTile(
        title: '课表',
        subtitle: weekLessonCount > 0 ? '本周 $weekLessonCount 节课' : '查看本周安排',
        icon: Icons.calendar_view_week,
        bg: c.tileRose,
        fg: c.onTileRose,
        onTap: () => _open(TimetablePage(
          session: session,
          onBack: () => Navigator.of(context).pop(),
          onSignOut: widget.onSignOut,
        )),
      ),
      _ServiceTile(
        title: '考试时间',
        subtitle: _examHint ?? '近期考试安排',
        icon: Icons.event_note,
        bg: c.tileAmber,
        fg: c.onTileAmber,
        onTap: () => _open(ExamsPage(
          session: session,
          onBack: () => Navigator.of(context).pop(),
          onSignOut: widget.onSignOut,
        )),
      ),
      _ServiceTile(
        title: '考试成绩',
        subtitle: _gradeHint ?? '已出分课程',
        icon: Icons.school,
        bg: c.tileRose,
        fg: c.onTileRose,
        onTap: () => _open(GradesPage(
          session: session,
          onBack: () => Navigator.of(context).pop(),
          onSignOut: widget.onSignOut,
        )),
      ),
      _ServiceTile(
        title: '空教室',
        subtitle: '第 ${session.referenceWeek} 周可查',
        icon: Icons.meeting_room,
        bg: c.tileSage,
        fg: c.onTileSage,
        onTap: () => _open(EmptyRoomsPage(
          session: session,
          onBack: () => Navigator.of(context).pop(),
          onSignOut: widget.onSignOut,
        )),
      ),
      _ServiceTile(
        title: '学分绩点',
        subtitle: 'GPA 概览',
        icon: Icons.analytics,
        bg: c.tileStone,
        fg: c.onTileStone,
        onTap: () => _showSoon(context, '学分绩点', '学分与 GPA 概览即将开放。'),
      ),
      _ServiceTile(
        title: '教务通知',
        subtitle: _noticeTotal == null
            ? '最新校园公告'
            : (_noticeTotal! > 0 ? '$_noticeTotal 条最新公告' : '暂无公告'),
        icon: Icons.campaign,
        bg: c.tileEmerald,
        fg: c.onTileEmerald,
        onTap: () => _open(NoticesPage(
          session: session,
          onBack: () => Navigator.of(context).pop(),
          onSignOut: widget.onSignOut,
        )),
      ),
    ];

    final String cardMeta;
    final String cardTitle;
    final String cardBody;
    if (next != null) {
      cardMeta = '今日下节 · ${next.startsAt}';
      cardTitle = next.name;
      cardBody = '${next.place} · ${next.teacher}';
    } else if (today.isNotEmpty) {
      cardMeta = '今日课已上完';
      cardTitle = '今天的课都结束了';
      cardBody = '共 ${today.length} 节 · 去课表看看本周安排';
    } else {
      cardMeta = '今日无课';
      cardTitle = '今天没有课程安排';
      cardBody = '休息一下也好 · 点此进入课表';
    }

    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surfaceLowest,
                border: Border(
                  bottom: BorderSide(color: c.outline.withValues(alpha: 0.55)),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${session.termLabel} · 第 ${session.referenceWeek} 周',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: c.muted, fontSize: 11),
                        ),
                        Text(
                          '贺州学院',
                          style: TextStyle(
                            color: c.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      badge,
                      style: TextStyle(color: c.ink, fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: '主题色',
                    onPressed: () => showThemePickerSheet(context),
                    icon: Icon(Icons.palette_outlined, color: c.muted, size: 20),
                    visualDensity: VisualDensity.compact,
                  ),
                  GestureDetector(
                    onTap: widget.onSignOut,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '退出',
                        style: TextStyle(
                          color: c.danger,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading && _week == null
                ? Center(child: CircularProgressIndicator(color: c.primary))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      children: [
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(_error!, style: TextStyle(color: c.danger)),
                          ),
                        Material(
                          color: c.primaryFill,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _open(TimetablePage(
                              session: session,
                              onBack: () => Navigator.of(context).pop(),
                              onSignOut: widget.onSignOut,
                            )),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.schedule,
                                          color: Colors.white, size: 18),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          cardMeta,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '进入课表',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.95),
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(Icons.arrow_forward,
                                          color: Colors.white, size: 14),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    cardTitle,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    cardBody,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.9),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '教务与校园服务',
                                style: TextStyle(
                                  color: c.ink,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Text(
                              '点击进入对应功能',
                              style: TextStyle(color: c.muted, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (var i = 0; i < tiles.length; i += 2) ...[
                          Row(
                            children: [
                              Expanded(child: _ServiceTileCard(tile: tiles[i])),
                              const SizedBox(width: 10),
                              Expanded(
                                child: i + 1 < tiles.length
                                    ? _ServiceTileCard(tile: tiles[i + 1])
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          '近期提醒',
                          style: TextStyle(
                            color: c.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _ReminderRow(
                          title: todayStatusTitle(today),
                          body: todaySummaryLine(today),
                          chip: today.isEmpty
                              ? '无课'
                              : (next == null ? '已上完' : '进行中'),
                          chipBg: next != null ? c.tileAmber : c.badgeBg,
                          chipFg: next != null ? c.onTileAmber : c.badgeFg,
                          onTap: () => _open(TimetablePage(
                            session: session,
                            onBack: () => Navigator.of(context).pop(),
                            onSignOut: widget.onSignOut,
                          )),
                        ),
                        if (_nextExamTitle != null) ...[
                          const SizedBox(height: 8),
                          _ReminderRow(
                            title: _nextExamTitle!,
                            body: (_nextExamBody?.isNotEmpty ?? false)
                                ? _nextExamBody!
                                : '查看考试安排',
                            chip: '考试',
                            chipBg: c.tileAmber,
                            chipFg: c.onTileAmber,
                            onTap: () => _open(ExamsPage(
                              session: session,
                              onBack: () => Navigator.of(context).pop(),
                              onSignOut: widget.onSignOut,
                            )),
                          ),
                        ],
                        const SizedBox(height: 8),
                        _ReminderRow(
                          title: _noticeTotal == null
                              ? '教务通知'
                              : '教务通知 · $_noticeTotal 条',
                          body: '通知 / 成绩 / 考试 / 空教室已可查看',
                          chip: _noticeTotal != null ? '已接入' : '通知',
                          chipBg: c.badgeBg,
                          chipFg: c.badgeFg,
                          onTap: () => _open(NoticesPage(
                            session: session,
                            onBack: () => Navigator.of(context).pop(),
                            onSignOut: widget.onSignOut,
                          )),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _showSoon(BuildContext context, String title, String body) {
    final c = CampusTheme.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: c.surfaceLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: c.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text('统一教务服务 · 即将开放',
                  style: TextStyle(color: c.muted, fontSize: 13)),
              const SizedBox(height: 14),
              Text(body, style: TextStyle(color: c.ink, fontSize: 14)),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    '知道了',
                    style: TextStyle(
                      color: c.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ServiceTile {
  const _ServiceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;
}

class _ServiceTileCard extends StatelessWidget {
  const _ServiceTileCard({required this.tile});

  final _ServiceTile tile;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final iconWell = c.isDark ? c.surfaceHigh : Colors.white.withValues(alpha: 0.85);
    return Material(
      color: tile.bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: tile.onTap,
        child: Container(
          height: 112,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.outline.withValues(alpha: 0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: iconWell,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(tile.icon, color: tile.fg, size: 20),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.open_in_new,
                    color: tile.fg.withValues(alpha: 0.7),
                    size: 18,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                tile.title,
                style: TextStyle(
                  color: tile.fg,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tile.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tile.fg.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.title,
    required this.body,
    required this.chip,
    required this.chipBg,
    required this.chipFg,
    required this.onTap,
  });

  final String title;
  final String body;
  final String chip;
  final Color chipBg;
  final Color chipFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Material(
      color: c.surfaceLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.outline.withValues(alpha: 0.55)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: c.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(color: c.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  chip,
                  style: TextStyle(color: chipFg, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
