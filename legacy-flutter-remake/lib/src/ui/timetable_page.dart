import 'package:flutter/material.dart';

import '../auth/auth_exception.dart';
import '../model/timetable_data.dart';
import '../session/timetable_session.dart';
import 'theme/campus_theme.dart';
import 'timetable_helpers.dart';

enum _TimetablePane { week, today, courses }

class TimetablePage extends StatefulWidget {
  const TimetablePage({
    super.key,
    required this.session,
    this.onBack,
    this.onSignOut,
  });

  final TimetableSession session;
  final VoidCallback? onBack;
  final VoidCallback? onSignOut;

  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  late int _week;
  TimetableWeek? _data;
  String? _error;
  bool _loading = true;
  bool _authFailed = false;
  _TimetablePane _pane = _TimetablePane.week;

  @override
  void initState() {
    super.initState();
    _week = widget.session.referenceWeek;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _authFailed = false;
    });
    try {
      final week = await widget.session.fetchWeek(_week);
      if (!mounted) return;
      setState(() {
        _data = week;
        _loading = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _authFailed = true;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '课表加载失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  void _shiftWeek(int delta) {
    final next = (_week + delta).clamp(1, widget.session.weekCount);
    if (next == _week) return;
    setState(() => _week = next);
    _load();
  }

  /// 始终展示完整作息轴（含晚间到 21:20），不因本周无晚课而截断。
  int get _periodCount {
    final axis = PeriodAxis.starts.length;
    final data = _data;
    if (data == null) return axis;
    var max = axis;
    for (var d = 0; d < 7; d++) {
      for (final lesson in data.lessonsAt(d)) {
        if (lesson.lastPeriod > max) max = lesson.lastPeriod;
      }
    }
    return max.clamp(axis, 12);
  }

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final isThisWeek = _week == widget.session.referenceWeek;
    final headerTitle = switch (_pane) {
      _TimetablePane.week => '第 $_week 周',
      _TimetablePane.today => '今日日程',
      _TimetablePane.courses => '全部课程',
    };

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
              child: Column(
                children: [
                  Row(
                    children: [
                      if (widget.onBack != null) ...[
                        _RoundIconBtn(
                          onPressed: widget.onBack!,
                          child: Icon(Icons.arrow_back, size: 18, color: c.ink),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${widget.session.termLabel} · 贺州学院',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: c.muted, fontSize: 11),
                            ),
                            GestureDetector(
                              onTap: _pane == _TimetablePane.week ? _openWeekPicker : null,
                              child: Row(
                                children: [
                                  Text(
                                    headerTitle,
                                    style: TextStyle(
                                      color: c.ink,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.25,
                                    ),
                                  ),
                                  if (_pane == _TimetablePane.week && isThisWeek) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.badgeBg,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '本周',
                                        style: TextStyle(
                                          color: c.badgeFg,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (_pane == _TimetablePane.week)
                                    Icon(Icons.expand_more, color: c.muted, size: 20),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.onSignOut != null)
                        TextButton(
                          onPressed: widget.onSignOut,
                          child: Text(
                            '退出',
                            style: TextStyle(
                              color: c.danger,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      if (_pane == _TimetablePane.week) ...[
                        _RoundIconBtn(
                          onPressed: _week > 1 && !_loading ? () => _shiftWeek(-1) : null,
                          child: Icon(Icons.chevron_left, color: c.ink),
                        ),
                        const SizedBox(width: 6),
                        _RoundIconBtn(
                          onPressed: _week < widget.session.weekCount && !_loading
                              ? () => _shiftWeek(1)
                              : null,
                          child: Icon(Icons.chevron_right, color: c.ink),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: c.surfaceLow,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: c.outline.withValues(alpha: 0.55)),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: Row(
                      children: [
                        _SegmentTab(
                          label: '周课表',
                          selected: _pane == _TimetablePane.week,
                          onTap: () => setState(() => _pane = _TimetablePane.week),
                        ),
                        _SegmentTab(
                          label: '今日日程',
                          selected: _pane == _TimetablePane.today,
                          onTap: () => setState(() => _pane = _TimetablePane.today),
                        ),
                        _SegmentTab(
                          label: '全部课程',
                          selected: _pane == _TimetablePane.courses,
                          onTap: () => setState(() => _pane = _TimetablePane.courses),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _buildBody(c)),
        ],
      ),
    );
  }

  Widget _buildBody(CampusPalette c) {
    if (_pane == _TimetablePane.today) {
      return _TodayPane(week: _data, onLessonTap: (lesson) => _showLesson(lesson, -1));
    }
    if (_pane == _TimetablePane.courses) return _CoursesPane(week: _data);

    if (_loading && _data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: c.primary),
            const SizedBox(height: 12),
            Text('正在读取课表…', style: TextStyle(color: c.muted, fontSize: 13)),
          ],
        ),
      );
    }
    if (_error != null && _data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: TextStyle(color: c.muted)),
            const SizedBox(height: 12),
            if (!_authFailed)
              TextButton(
                onPressed: _load,
                child: Text('重试', style: TextStyle(color: c.primary)),
              ),
            if (_authFailed && widget.onSignOut != null)
              TextButton(
                onPressed: widget.onSignOut,
                child: Text('重新登录', style: TextStyle(color: c.primary)),
              ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
          child: _QingTongWeekGrid(
            week: _data!,
            periodCount: _periodCount,
            onLessonTap: _showLesson,
          ),
        ),
        if (_loading)
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }

  Future<void> _openWeekPicker() async {
    final c = CampusTheme.of(context);
    final selected = await showDialog<int>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: c.surfaceLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: c.outline.withValues(alpha: 0.55)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '选择周次',
                        style: TextStyle(
                          color: c.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: c.muted, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var rowStart = 1; rowStart <= widget.session.weekCount; rowStart += 4)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        for (var w = rowStart; w < rowStart + 4; w++)
                          Expanded(
                            child: w > widget.session.weekCount
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: _WeekCell(
                                      week: w,
                                      selected: w == _week,
                                      isReference: w == widget.session.referenceWeek,
                                      onTap: () => Navigator.pop(context, w),
                                    ),
                                  ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (selected != null && selected != _week) {
      setState(() => _week = selected);
      _load();
    }
  }

  void _showLesson(Lesson lesson, int day) {
    final c = CampusTheme.of(context);
    final dateLabel = day >= 0 && _data != null
        ? () {
            final date = _data!.dateAt(day);
            return '${date.month}月${date.day}日';
          }()
        : null;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: c.surfaceLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lesson.name,
                style: TextStyle(
                  color: c.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(lesson.periods, style: TextStyle(color: c.muted, fontSize: 13)),
              const SizedBox(height: 16),
              Text(
                '上课时间  ${lesson.startsAt}–${lesson.endsAt}',
                style: TextStyle(color: c.ink, fontSize: 14),
              ),
              Text(
                '上课地点  ${lesson.place.isEmpty ? '地点待定' : lesson.place}',
                style: TextStyle(color: c.ink, fontSize: 14),
              ),
              Text(
                '任课教师  ${lesson.teacher.isEmpty ? '教师待定' : lesson.teacher}',
                style: TextStyle(color: c.ink, fontSize: 14),
              ),
              if (dateLabel != null)
                Text('日期  $dateLabel', style: TextStyle(color: c.ink, fontSize: 14)),
              if (lesson.practice)
                Text('类型  实践课', style: TextStyle(color: c.ink, fontSize: 14)),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    '知道了',
                    style: TextStyle(color: c.primary, fontWeight: FontWeight.w600),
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

class _RoundIconBtn extends StatelessWidget {
  const _RoundIconBtn({required this.child, this.onPressed});

  final Widget child;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Material(
      color: c.surfaceLow,
      shape: CircleBorder(
        side: BorderSide(color: c.outline.withValues(alpha: 0.55)),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(width: 36, height: 36, child: Center(child: child)),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Expanded(
      child: Material(
        color: selected ? c.primaryFill : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : c.muted,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekCell extends StatelessWidget {
  const _WeekCell({
    required this.week,
    required this.selected,
    required this.isReference,
    required this.onTap,
  });

  final int week;
  final bool selected;
  final bool isReference;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Material(
      color: selected ? c.primaryFill : c.surfaceLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? c.primaryFill : c.outline.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            children: [
              Text(
                '第$week周',
                style: TextStyle(
                  color: selected ? Colors.white : c.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isReference)
                Text(
                  '本周',
                  style: TextStyle(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.85)
                        : c.primary,
                    fontSize: 10,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QingTongWeekGrid extends StatelessWidget {
  const _QingTongWeekGrid({
    required this.week,
    required this.periodCount,
    required this.onLessonTap,
  });

  final TimetableWeek week;
  final int periodCount;
  final void Function(Lesson lesson, int day) onLessonTap;

  static const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];
  static const _timeCol = 32.0;
  static const _rowHeight = 52.0;
  static const _gutter = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final todayIndex = List.generate(7, (i) => i).firstWhere(
      (d) {
        final date = week.dateAt(d);
        return DateTime(date.year, date.month, date.day) == today;
      },
      orElse: () => -1,
    );
    final gridHeight =
        _rowHeight * periodCount + _gutter * (periodCount - 1).clamp(0, 99);

    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: _timeCol,
              child: Text(
                '月',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: c.muted,
                  fontSize: 10,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            for (var d = 0; d < 7; d++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: d == todayIndex ? c.primaryFill : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _weekdays[d],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: d == todayIndex ? Colors.white : c.muted,
                        ),
                      ),
                      Text(
                        week.dateAt(d).day.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: 10,
                          fontFamily: 'monospace',
                          color: d == todayIndex
                              ? Colors.white.withValues(alpha: 0.9)
                              : c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: gridHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _timeCol,
                child: Column(
                  children: [
                    for (var p = 1; p <= periodCount; p++)
                      Container(
                        height: _rowHeight,
                        margin: EdgeInsets.only(
                          bottom: p < periodCount ? _gutter : 0,
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$p',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: p >= 9 ? c.primary : c.ink,
                              ),
                            ),
                            Text(
                              p - 1 < PeriodAxis.starts.length
                                  ? PeriodAxis.starts[p - 1]
                                  : '',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 9,
                                color: c.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              for (var d = 0; d < 7; d++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: d == todayIndex
                        ? BoxDecoration(
                            color: c.surfaceVariant.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(6),
                          )
                        : null,
                    child: Stack(
                      children: [
                        for (final lesson in week.lessonsAt(d))
                          if (lesson.firstPeriod <= periodCount)
                            _LessonBlock(
                              lesson: lesson,
                              day: d,
                              periodCount: periodCount,
                              onLessonTap: onLessonTap,
                            ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TodayPane extends StatelessWidget {
  const _TodayPane({required this.week, required this.onLessonTap});

  final TimetableWeek? week;
  final ValueChanged<Lesson> onLessonTap;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final dark = c.isDark;
    final lessons = todayLessonsOf(week);
    final next = upcomingLesson(lessons);
    final summary = todaySummaryLine(lessons);

    if (week == null) {
      return Center(child: Text('课表加载中…', style: TextStyle(color: c.muted)));
    }

    final Color bannerBg;
    final Color bannerFg;
    final String bannerTitle;
    final String bannerBody;
    if (lessons.isEmpty) {
      bannerBg = c.surfaceContainer;
      bannerFg = c.ink;
      bannerTitle = '今日无课';
      bannerBody = '今天没有课程安排，休息一下也好。';
    } else if (next == null) {
      bannerBg = c.tileSage;
      bannerFg = c.onTileSage;
      bannerTitle = '今日课已上完';
      bannerBody = '今天的 ${lessons.length} 节课都结束了。';
    } else {
      bannerBg = c.tileAmber;
      bannerFg = c.onTileAmber;
      bannerTitle = '下一节课 · ${next.startsAt} 开始';
      bannerBody = '${next.name} · ${next.place}';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bannerBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.outline.withValues(alpha: 0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (next != null) ...[
                    Icon(Icons.notifications_active, color: bannerFg, size: 18),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      bannerTitle,
                      style: TextStyle(
                        color: bannerFg,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (next != null)
                    Text(
                      next.periods,
                      style: TextStyle(
                        color: bannerFg,
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (next != null) ...[
                Text(
                  next.name,
                  style: TextStyle(
                    color: bannerFg,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.location_on, color: bannerFg, size: 16),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        next.place,
                        style: TextStyle(color: bannerFg, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.person, color: bannerFg, size: 16),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        next.teacher,
                        style: TextStyle(color: bannerFg, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Text(
                  bannerBody,
                  style: TextStyle(
                    color: bannerFg.withValues(alpha: 0.9),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary,
                  style: TextStyle(
                    color: bannerFg.withValues(alpha: 0.75),
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '今日课程',
          style: TextStyle(
            color: c.ink,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        if (lessons.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.surfaceLowest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.outline.withValues(alpha: 0.5)),
            ),
            child: Column(
              children: [
                Text(
                  '今天没有课程安排',
                  style: TextStyle(
                    color: c.muted,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '去「周课表」看看本周其它安排吧',
                  style: TextStyle(
                    color: c.muted.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else
          for (final lesson in lessons) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: CoursePalette.tileOf(lesson.name, dark: dark).$1,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onLessonTap(lesson),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: c.outline.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Builder(
                      builder: (context) {
                        final colors =
                            CoursePalette.tileOf(lesson.name, dark: dark);
                        final status = lessonStatus(lesson);
                        final statusLabel = switch (status) {
                          LessonStatus.ongoing => '进行中',
                          LessonStatus.upcoming => '未开始',
                          LessonStatus.done => '已结束',
                        };
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    lesson.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: colors.$2,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.surfaceLowest
                                        .withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: TextStyle(
                                      color: c.ink,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${lesson.startsAt}–${lesson.endsAt} · ${lesson.periods}',
                              style: TextStyle(
                                color: colors.$2,
                                fontSize: 12,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${lesson.place} · ${lesson.teacher}',
                              style: TextStyle(
                                color: colors.$2.withValues(alpha: 0.85),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
      ],
    );
  }
}

enum _CourseFilter { all, theory, practice }

class _CoursesPane extends StatefulWidget {
  const _CoursesPane({required this.week});

  final TimetableWeek? week;

  @override
  State<_CoursesPane> createState() => _CoursesPaneState();
}

class _CoursesPaneState extends State<_CoursesPane> {
  _CourseFilter _filter = _CourseFilter.all;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final dark = c.isDark;
    if (widget.week == null) {
      return Center(child: Text('课表加载中…', style: TextStyle(color: c.muted)));
    }
    final all = aggregateCourses(widget.week);
    final courses = switch (_filter) {
      _CourseFilter.all => all,
      _CourseFilter.practice => all.where((e) => e.practice).toList(),
      _CourseFilter.theory => all.where((e) => !e.practice).toList(),
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              _courseChip('全部', _filter == _CourseFilter.all, () {
                setState(() => _filter = _CourseFilter.all);
              }),
              const SizedBox(width: 8),
              _courseChip('理论', _filter == _CourseFilter.theory, () {
                setState(() => _filter = _CourseFilter.theory);
              }),
              const SizedBox(width: 8),
              _courseChip('实践', _filter == _CourseFilter.practice, () {
                setState(() => _filter = _CourseFilter.practice);
              }),
            ],
          ),
        ),
        Expanded(
          child: courses.isEmpty
              ? Center(
                  child: Text(
                    all.isEmpty ? '本周暂无课程' : '该分类下没有课程',
                    style: TextStyle(color: c.muted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final course = courses[index];
                    final colors =
                        CoursePalette.tileOf(course.name, dark: dark);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: c.surfaceLowest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: c.outline.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: colors.$1,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: c.outline.withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        course.name,
                                        style: TextStyle(
                                          color: c.ink,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${course.practice ? '实践课' : '理论课'} · ${course.teacher}',
                                        style: TextStyle(
                                          color: c.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.$1,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    course.practice ? '实践' : '理论',
                                    style: TextStyle(
                                      color: colors.$2,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              course.places.isEmpty
                                  ? '地点待定'
                                  : course.places.join(' · '),
                              style: TextStyle(color: c.muted, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              course.periodsLabel,
                              style: TextStyle(color: c.muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _courseChip(String label, bool selected, VoidCallback onTap) {
    final c = CampusTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.primaryFill : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? c.primaryFill : c.outline.withValues(alpha: 0.6),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : c.ink,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _LessonBlock extends StatelessWidget {
  const _LessonBlock({
    required this.lesson,
    required this.day,
    required this.periodCount,
    required this.onLessonTap,
  });

  final Lesson lesson;
  final int day;
  final int periodCount;
  final void Function(Lesson lesson, int day) onLessonTap;

  static const _rowHeight = 52.0;
  static const _gutter = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final start = (lesson.firstPeriod - 1).clamp(0, 99);
    final end = lesson.lastPeriod.clamp(1, periodCount);
    final span = (end - start).clamp(1, 99);
    final colors = CoursePalette.tileOf(lesson.name, dark: c.isDark);
    return Positioned(
      top: (_rowHeight + _gutter) * start,
      left: 1,
      right: 1,
      height: _rowHeight * span + _gutter * (span - 1),
      child: Material(
        color: colors.$1,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onLessonTap(lesson, day),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: c.outline.withValues(alpha: 0.55)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    lesson.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.$2,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
                Text(
                  lesson.place,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.$2, fontSize: 9),
                ),
                Text(
                  lesson.teacher,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.$2.withValues(alpha: 0.8),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
