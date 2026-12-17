import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;

import 'auth_service.dart';
import 'campus_theme.dart';
import 'timetable_data.dart';

const _weekdayNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
const _tabular = [FontFeature.tabularFigures()];

/// 左侧节次轴默认开课时间（与教务常见作息对齐，课块仍用真实 startsAt）。
const _periodStarts = [
  '08:00',
  '08:50',
  '10:00',
  '10:50',
  '14:00',
  '14:50',
  '15:55',
  '16:45',
  '19:00',
  '19:50',
  '20:40',
  '21:30',
];

const _axisWidth = 38.0;
const _rowHeight = 56.0;
const _gutter = 4.0;

class TimetablePage extends StatefulWidget {
  const TimetablePage({
    super.key,
    required this.repository,
    required this.onSignOut,
    this.onBack,
  });

  final TimetableRepository repository;
  final VoidCallback onSignOut;
  final VoidCallback? onBack;

  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  late int _week;
  late Future<TimetableWeek> _schedule;
  String? _serverTerm;
  bool _showWeekend = false;
  int _tab = 0; // 0 周课表 · 1 今日 · 2 课程表

  @override
  void initState() {
    super.initState();
    _week = widget.repository.referenceWeek;
    _fetchWeek();
  }

  void _fetchWeek() {
    final request = widget.repository.fetchWeek(_week);
    _schedule = request;
    request.then((result) {
      final term = result.termLabel;
      if (mounted &&
          identical(_schedule, request) &&
          term != null &&
          term.isNotEmpty) {
        setState(() => _serverTerm = term);
      }
    }).ignore();
  }

  void _loadWeek(int week) {
    if (week < 1 || week > widget.repository.weekCount) return;
    setState(() {
      _week = week;
      _fetchWeek();
    });
  }

  String _dayName(TimetableWeek week, int day) =>
      week.weekdays['${day + 1}'] ?? _weekdayNames[day];

  int _todayColumn(TimetableWeek week, DateTime reference) {
    for (var day = 0; day < 7; day++) {
      final date = week.dateAt(day);
      if (date.year == reference.year &&
          date.month == reference.month &&
          date.day == reference.day) {
        return day;
      }
    }
    return -1;
  }

  int _periodCount(TimetableWeek week) {
    var max = 10;
    for (final lessons in week.lessonsByDay.values) {
      for (final lesson in lessons) {
        if (lesson.lastPeriod > max) max = lesson.lastPeriod;
      }
    }
    return max.clamp(8, 12);
  }

  /// 当前周内、相对现在最近的一节未结束课程。
  (Lesson, int)? _nextLesson(TimetableWeek week, DateTime now) {
    final todayCol = _todayColumn(week, now);
    if (todayCol < 0) return null;
    final nowMinutes = now.hour * 60 + now.minute;

    int? minutesOf(String hhmm) {
      final parts = hhmm.split(':');
      if (parts.length != 2) return null;
      final hh = int.tryParse(parts[0]);
      final mm = int.tryParse(parts[1]);
      if (hh == null || mm == null) return null;
      return hh * 60 + mm;
    }

    for (var day = todayCol; day < 7; day++) {
      final lessons = [...week.lessonsAt(day)]
        ..sort((a, b) => a.firstPeriod.compareTo(b.firstPeriod));
      for (final lesson in lessons) {
        if (day > todayCol) return (lesson, day);
        final end = minutesOf(lesson.endsAt);
        if (end != null && end > nowMinutes) return (lesson, day);
      }
    }
    return null;
  }

  List<Lesson> _uniqueCourses(TimetableWeek week) {
    final seen = <String>{};
    final out = <Lesson>[];
    for (var day = 0; day < 7; day++) {
      for (final lesson in week.lessonsAt(day)) {
        if (seen.add(lesson.name)) out.add(lesson);
      }
    }
    out.sort((a, b) => a.name.compareTo(b.name));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final reference = widget.repository.referenceDate;
    final current = widget.repository.referenceWeek;
    final bg = CampusColors.resolve(context, CampusColors.background);
    final surface = CampusColors.resolve(context, CampusColors.surface);
    final line = CampusColors.resolve(context, CampusColors.line);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final brand = CampusColors.resolve(context, CampusColors.brand);
    final term = _serverTerm ?? widget.repository.termLabel;

    return CupertinoPageScaffold(
      backgroundColor: bg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: surface,
                border: Border(bottom: BorderSide(color: line, width: 0.5)),
              ),
              child: CampusContent(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.onBack != null) ...[
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(32, 32),
                              onPressed: widget.onBack,
                              child: Icon(
                                CupertinoIcons.chevron_back,
                                size: 22,
                                color: muted,
                                semanticLabel: '返回',
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  term,
                                  style: TextStyle(
                                    color: muted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: _chooseWeek,
                                  behavior: HitTestBehavior.opaque,
                                  child: Row(
                                    children: [
                                      Text(
                                        '第 $_week 周',
                                        style: TextStyle(
                                          color: ink,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.25,
                                          fontFeatures: _tabular,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _WeekBadge(isCurrent: _week == current),
                                      Icon(
                                        CupertinoIcons.chevron_down,
                                        size: 16,
                                        color: muted,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _RoundIconButton(
                            icon: CupertinoIcons.chevron_left,
                            label: '上一周',
                            onPressed: _week > 1
                                ? () => _loadWeek(_week - 1)
                                : null,
                          ),
                          const SizedBox(width: 6),
                          _RoundIconButton(
                            icon: CupertinoIcons.chevron_right,
                            label: '下一周',
                            onPressed: _week < widget.repository.weekCount
                                ? () => _loadWeek(_week + 1)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FutureBuilder<TimetableWeek>(
                        future: _schedule,
                        builder: (context, snapshot) {
                          final week = snapshot.data;
                          final next = week == null
                              ? null
                              : _nextLesson(week, reference);
                          return Row(
                            children: [
                              Expanded(
                                child: next == null
                                    ? const SizedBox.shrink()
                                    : _NextClassChip(
                                        lesson: next.$1,
                                        onTap: () => _showLesson(
                                          next.$1,
                                          dayLabel: _dayName(week!, next.$2),
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 8),
                              _WeekendToggle(
                                pressed: _showWeekend,
                                onPressed: () => setState(
                                  () => _showWeekend = !_showWeekend,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: CampusContent(
                child: FutureBuilder<TimetableWeek>(
                  future: _schedule,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const _ScheduleState(
                        title: '正在读取课表…',
                        indicator: CupertinoActivityIndicator(),
                      );
                    }
                    if (!snapshot.hasData) {
                      final error = snapshot.error;
                      final message = error is AuthException
                          ? error.message
                          : '请检查网络连接，或稍后再试。';
                      return _ScheduleState(
                        title: '课表暂未加载',
                        message: message,
                        indicator: const Icon(
                          CupertinoIcons.exclamationmark_circle,
                        ),
                        actions: [
                          CupertinoButton(
                            onPressed: () => _loadWeek(_week),
                            child: const Text('重试'),
                          ),
                          if (error is AuthException && message.contains('失效'))
                            CupertinoButton(
                              onPressed: widget.onSignOut,
                              child: const Text('重新登录'),
                            ),
                        ],
                      );
                    }

                    final week = snapshot.data!;
                    if (_tab == 2) {
                      return _CourseCatalog(
                        courses: _uniqueCourses(week),
                        onOpen: (lesson) => _showLesson(lesson),
                      );
                    }

                    return _WeekGrid(
                      week: week,
                      showWeekend: _showWeekend,
                      todayColumn: _todayColumn(week, reference),
                      periodCount: _periodCount(week),
                      dayNames: List.generate(7, (d) => _dayName(week, d)),
                      onLessonTap: (lesson, day) =>
                          _showLesson(lesson, dayLabel: _dayName(week, day)),
                    );
                  },
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: line, width: 0.5)),
              ),
              child: SafeArea(
                top: false,
                child: CampusContent(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _NavItem(
                            icon: Icons.calendar_view_week_rounded,
                            label: '周课表',
                            active: _tab == 0,
                            brand: brand,
                            muted: muted,
                            onTap: () => setState(() => _tab = 0),
                          ),
                        ),
                        Expanded(
                          child: _NavItem(
                            icon: Icons.today_rounded,
                            label: '今日',
                            active: _tab == 1,
                            brand: brand,
                            muted: muted,
                            onTap: () {
                              setState(() => _tab = 1);
                              _loadWeek(current);
                            },
                          ),
                        ),
                        Expanded(
                          child: _NavItem(
                            icon: Icons.menu_book_rounded,
                            label: '课程表',
                            active: _tab == 2,
                            brand: brand,
                            muted: muted,
                            onTap: () => setState(() => _tab = 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _chooseWeek() async {
    final selected = await showCupertinoModalPopup<int>(
      context: context,
      semanticsDismissible: true,
      builder: (context) => _WeekPickerSheet(
        weekCount: widget.repository.weekCount,
        current: _week,
        referenceWeek: widget.repository.referenceWeek,
      ),
    );
    if (mounted && selected != null) _loadWeek(selected);
  }

  void _showLesson(Lesson lesson, {String? dayLabel}) {
    final timeLine = [
      ?dayLabel,
      lesson.periods,
      '${lesson.startsAt}–${lesson.endsAt}',
    ].join(' · ');
    showCupertinoModalPopup<void>(
      context: context,
      semanticsDismissible: true,
      builder: (context) => _CourseDetailSheet(
        lesson: lesson,
        timeLine: timeLine,
      ),
    );
  }
}

class _WeekBadge extends StatelessWidget {
  const _WeekBadge({required this.isCurrent});
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = isCurrent
        ? (const Color(0xFFDDF4E8), const Color(0xFF003823))
        : (
            CampusColors.resolve(context, CampusColors.secondarySurface),
            CampusColors.resolve(context, CampusColors.muted),
          );
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isCurrent ? '本周' : '非本周',
        style: TextStyle(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final line = CampusColors.resolve(context, CampusColors.line);
    final fill = CampusColors.resolve(context, CampusColors.secondarySurface);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(32, 32),
      onPressed: onPressed,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(color: line.withValues(alpha: 0.55), width: 0.5),
        ),
        child: Icon(icon, size: 16, color: muted, semanticLabel: label),
      ),
    );
  }
}

class _NextClassChip extends StatelessWidget {
  const _NextClassChip({required this.lesson, required this.onTap});

  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFEDE5);
    const fg = Color(0xFF532200);
    final line = CampusColors.resolve(context, CampusColors.line);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: line.withValues(alpha: 0.45), width: 0.5),
        ),
        child: Row(
          children: [
            const Icon(Icons.schedule_rounded, size: 14, color: fg),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '下节 ${lesson.startsAt} ${lesson.name} · ${lesson.place}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: fg,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  fontFeatures: _tabular,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekendToggle extends StatelessWidget {
  const _WeekendToggle({required this.pressed, required this.onPressed});
  final bool pressed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final brand = CampusColors.resolve(context, CampusColors.brand);
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final fill = pressed
        ? brand.withValues(alpha: 0.12)
        : CampusColors.resolve(context, CampusColors.secondarySurface);
    final line = CampusColors.resolve(context, CampusColors.line);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(28, 28),
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: pressed
                ? brand.withValues(alpha: 0.35)
                : line.withValues(alpha: 0.55),
            width: 0.5,
          ),
        ),
        child: Text(
          '含周末',
          style: TextStyle(
            color: pressed ? brand : muted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _WeekGrid extends StatelessWidget {
  const _WeekGrid({
    required this.week,
    required this.showWeekend,
    required this.todayColumn,
    required this.periodCount,
    required this.dayNames,
    required this.onLessonTap,
  });

  final TimetableWeek week;
  final bool showWeekend;
  final int todayColumn;
  final int periodCount;
  final List<String> dayNames;
  final void Function(Lesson lesson, int day) onLessonTap;

  @override
  Widget build(BuildContext context) {
    final dayCount = showWeekend ? 7 : 5;
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final brand = CampusColors.resolve(context, CampusColors.brand);
    final line = CampusColors.resolve(context, CampusColors.line);
    final month = week.monday.month;

    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      children: [
        Row(
          children: [
            SizedBox(
              width: _axisWidth,
              child: Text(
                '$month月',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                  fontFeatures: _tabular,
                ),
              ),
            ),
            for (var day = 0; day < dayCount; day++) ...[
              if (day > 0) const SizedBox(width: _gutter),
              Expanded(
                child: _DayHeader(
                  name: dayNames[day],
                  date: week.dateAt(day),
                  isToday: day == todayColumn,
                  brand: brand,
                  muted: muted,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: periodCount * _rowHeight + (periodCount - 1) * _gutter,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _axisWidth,
                child: Column(
                  children: [
                    for (var p = 0; p < periodCount; p++) ...[
                      if (p > 0) const SizedBox(height: _gutter),
                      SizedBox(
                        height: _rowHeight,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${p + 1}',
                              style: TextStyle(
                                color: ink,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                fontFeatures: _tabular,
                              ),
                            ),
                            Text(
                              p < _periodStarts.length ? _periodStarts[p] : '',
                              style: TextStyle(
                                color: muted,
                                fontSize: 9,
                                fontFeatures: _tabular,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              for (var day = 0; day < dayCount; day++) ...[
                if (day > 0) const SizedBox(width: _gutter),
                Expanded(
                  child: Stack(
                    children: [
                      if (day == todayColumn)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: brand.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      for (var p = 0; p < periodCount; p++)
                        Positioned(
                          top: p * (_rowHeight + _gutter) + _rowHeight,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 0.5,
                            color: line.withValues(
                              alpha: p.isOdd ? 0.45 : 0.2,
                            ),
                          ),
                        ),
                      for (final lesson in week.lessonsAt(day))
                        if (lesson.firstPeriod >= 1 &&
                            lesson.firstPeriod <= periodCount)
                          Positioned(
                            top: (lesson.firstPeriod - 1) *
                                (_rowHeight + _gutter),
                            left: 0,
                            right: 0,
                            height: (lesson.lastPeriod.clamp(1, periodCount) -
                                        lesson.firstPeriod +
                                        1) *
                                    (_rowHeight + _gutter) -
                                _gutter,
                            child: _CourseTile(
                              lesson: lesson,
                              onTap: () => onLessonTap(lesson, day),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.name,
    required this.date,
    required this.isToday,
    required this.brand,
    required this.muted,
  });

  final String name;
  final DateTime date;
  final bool isToday;
  final Color brand;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final fg = isToday ? CupertinoColors.white : muted;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: isToday ? brand : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            name,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            date.day.toString().padLeft(2, '0'),
            style: TextStyle(
              color: isToday ? CupertinoColors.white : muted,
              fontSize: 11,
              fontFeatures: _tabular,
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({required this.lesson, required this.onTap});
  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = CoursePalette.tileOf(context, lesson.name);
    final line = CampusColors.resolve(context, CampusColors.line);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: line.withValues(alpha: 0.35), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                lesson.name,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
            Text(
              lesson.place,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 10, height: 1.2),
            ),
            Text(
              lesson.teacher,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg.withValues(alpha: 0.8),
                fontSize: 10,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCatalog extends StatelessWidget {
  const _CourseCatalog({required this.courses, required this.onOpen});
  final List<Lesson> courses;
  final ValueChanged<Lesson> onOpen;

  @override
  Widget build(BuildContext context) {
    if (courses.isEmpty) {
      return const _ScheduleState(
        title: '本周暂无课程',
        message: '切换周次或稍后再查看。',
        indicator: Icon(CupertinoIcons.book),
      );
    }
    final muted = CampusColors.resolve(context, CampusColors.muted);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: courses.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final lesson = courses[index];
        final (bg, fg) = CoursePalette.tileOf(context, lesson.name);
        return GestureDetector(
          onTap: () => onOpen(lesson),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.name,
                        style: TextStyle(
                          color: fg,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${lesson.place} · ${lesson.teacher}',
                        style: TextStyle(
                          color: fg.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(CupertinoIcons.chevron_right, size: 16, color: muted),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.brand,
    required this.muted,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color brand;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? brand : muted;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(vertical: 6),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleState extends StatelessWidget {
  const _ScheduleState({
    required this.title,
    required this.indicator,
    this.message,
    this.actions = const [],
  });
  final String title;
  final String? message;
  final Widget indicator;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: CampusCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  ExcludeSemantics(child: indicator),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: CampusColors.resolve(
                          context,
                          CampusColors.muted,
                        ),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (actions.isNotEmpty)
              Wrap(alignment: WrapAlignment.center, children: actions),
          ],
        ),
      ),
    ),
  );
}

class _WeekPickerSheet extends StatelessWidget {
  const _WeekPickerSheet({
    required this.weekCount,
    required this.current,
    required this.referenceWeek,
  });

  final int weekCount;
  final int current;
  final int referenceWeek;

  @override
  Widget build(BuildContext context) {
    final bg = CampusColors.resolve(context, CampusColors.background);
    final brand = CampusColors.resolve(context, CampusColors.brand);
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final fill = CampusColors.resolve(context, CampusColors.secondarySurface);
    final line = CampusColors.resolve(context, CampusColors.line);

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(context).height * 0.55,
          ),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: line.withValues(alpha: 0.4),
                width: 0.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '选择周次',
                        style: TextStyle(
                          color: ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(32, 32),
                      onPressed: () => Navigator.pop(context),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: fill,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.xmark,
                          size: 14,
                          color: muted,
                          semanticLabel: '关闭',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.2,
                    ),
                    itemCount: weekCount,
                    itemBuilder: (context, index) {
                      final week = index + 1;
                      final selected = week == current;
                      final isRef = week == referenceWeek;
                      return CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.pop(context, week),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected ? brand : fill,
                            borderRadius: BorderRadius.circular(8),
                            border: selected
                                ? null
                                : Border.all(
                                    color: line.withValues(alpha: 0.45),
                                    width: 0.5,
                                  ),
                          ),
                          child: Text(
                            isRef ? '第$week周·本' : '第$week周',
                            style: TextStyle(
                              color: selected ? CupertinoColors.white : ink,
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    },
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

class _CourseDetailSheet extends StatelessWidget {
  const _CourseDetailSheet({required this.lesson, required this.timeLine});
  final Lesson lesson;
  final String timeLine;

  @override
  Widget build(BuildContext context) {
    final bg = CampusColors.resolve(context, CampusColors.background);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final brand = CampusColors.resolve(context, CampusColors.brand);
    final fill = CampusColors.resolve(context, CampusColors.secondarySurface);
    final line = CampusColors.resolve(context, CampusColors.line);
    final (tileBg, tileFg) = CoursePalette.tileOf(context, lesson.name);

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: line.withValues(alpha: 0.4),
                width: 0.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.name,
                            style: TextStyle(
                              color: ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            lesson.practice
                                ? '实践课 · ${lesson.periods}'
                                : lesson.periods,
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(32, 32),
                      onPressed: () => Navigator.pop(context),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: fill,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.xmark,
                          size: 14,
                          color: muted,
                          semanticLabel: '关闭',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DetailRow(
                  icon: Icons.schedule_rounded,
                  label: '上课时间',
                  value: timeLine,
                  brand: brand,
                  fill: fill,
                  muted: muted,
                  ink: ink,
                ),
                const SizedBox(height: 8),
                _DetailRow(
                  icon: Icons.location_on_rounded,
                  label: '上课地点',
                  value: lesson.place,
                  brand: brand,
                  fill: fill,
                  muted: muted,
                  ink: ink,
                ),
                const SizedBox(height: 8),
                _DetailRow(
                  icon: Icons.person_rounded,
                  label: '任课教师',
                  value: lesson.teacher,
                  brand: brand,
                  fill: fill,
                  muted: muted,
                  ink: ink,
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: brand,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '知道了',
                        style: TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 28,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tileBg,
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: tileFg.withValues(alpha: 0.2)),
                    ),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.brand,
    required this.fill,
    required this.muted,
    required this.ink,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color brand;
  final Color fill;
  final Color muted;
  final Color ink;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Icon(icon, size: 22, color: brand),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: muted, fontSize: 11)),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  fontFeatures: _tabular,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
