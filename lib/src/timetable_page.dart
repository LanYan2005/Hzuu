import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'campus_theme.dart';
import 'timetable_data.dart';

const _weekdayNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

class TimetablePage extends StatefulWidget {
  const TimetablePage({
    super.key,
    required this.repository,
    required this.onSignOut,
  });

  final TimetableRepository repository;
  final VoidCallback onSignOut;

  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  late int _selectedWeek;
  int? _selectedDay;
  late Future<TimetableWeek> _weekFuture;
  String? _serverTermLabel;

  @override
  void initState() {
    super.initState();
    _selectedWeek = widget.repository.referenceWeek;
    final today = widget.repository.referenceDate;
    _selectedDay = today.weekday - 1;
    _weekFuture = widget.repository.fetchWeek(_selectedWeek);
    _weekFuture.then((week) {
      if (!mounted || week.termLabel == null || week.termLabel!.isEmpty) return;
      setState(() => _serverTermLabel = week.termLabel);
    }).ignore();
  }

  void _loadWeek(int week) {
    if (week < 1 || week > widget.repository.weekCount) return;
    setState(() {
      _selectedWeek = week;
      _weekFuture = widget.repository.fetchWeek(week);
      _weekFuture.then((result) {
        if (!mounted || result.termLabel == null || result.termLabel!.isEmpty) {
          return;
        }
        setState(() => _serverTermLabel = result.termLabel);
      }).ignore();
    });
  }

  String _dateLabel(DateTime date) => '${date.month}月${date.day}日';

  String _weekdayName(TimetableWeek week, int index) =>
      week.weekdays['${index + 1}'] ?? _weekdayNames[index];

  bool _isToday(DateTime date) {
    final today = widget.repository.referenceDate;
    return date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 20,
      title: const Row(
        children: [
          CampusMark(),
          SizedBox(width: 11),
          Text('贺院课表', style: TextStyle(fontWeight: FontWeight.w800)),
          SizedBox(width: 10),
          Text(
            '演示课表',
            style: TextStyle(
              color: CampusColor.pine,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: '更多',
          onSelected: (value) {
            if (value == 'logout') widget.onSignOut();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'logout', child: Text('返回登录页')),
          ],
        ),
      ],
    ),
    body: SafeArea(
      child: FutureBuilder<TimetableWeek>(
        future: _weekFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is AuthException
                ? error.message
                : '课表加载失败，请稍后重试。';
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      color: CampusColor.pine,
                      size: 38,
                    ),
                    const SizedBox(height: 12),
                    Text(message, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => _loadWeek(_selectedWeek),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('重试'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildContent(snapshot.data!);
        },
      ),
    ),
  );

  Widget _buildContent(TimetableWeek week) {
    final selectedDay = _selectedDay;
    final visibleDay = selectedDay ?? 0;
    final selectedDate = week.dateAt(visibleDay);
    final dayLessons = week.lessonsAt(visibleDay);

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverList.list(
                  children: [
                    _WeekHeader(
                      week: _selectedWeek,
                      total: widget.repository.weekCount,
                      term:
                          week.termLabel ??
                          _serverTermLabel ??
                          widget.repository.termLabel,
                      onPrevious: () => _loadWeek(_selectedWeek - 1),
                      onNext: () => _loadWeek(_selectedWeek + 1),
                      onChoose: _showWeekPicker,
                    ),
                    const SizedBox(height: 20),
                    _WeekStrip(
                      week: week,
                      dayNames: List.generate(
                        7,
                        (index) => _weekdayName(week, index),
                      ),
                      selectedDay: selectedDay,
                      isToday: _isToday,
                      onSelect: (day) => setState(() => _selectedDay = day),
                    ),
                    const SizedBox(height: 22),
                    _TodayHeading(
                      dateLabel: _dateLabel(selectedDate),
                      dayName: _weekdayName(week, visibleDay),
                      count: dayLessons.length,
                    ),
                    const SizedBox(height: 13),
                  ],
                ),
              ),
              if (selectedDay != null && dayLessons.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList.separated(
                    itemCount: dayLessons.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _LessonCard(
                      lesson: dayLessons[index],
                      onTap: () => _showLesson(dayLessons[index]),
                    ),
                  ),
                )
              else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: selectedDay == null
                      ? const _PickDayEmpty()
                      : _FreeDay(date: selectedDate),
                ),
            ],
          ),
        ),
        _WeekFooter(
          onCurrentWeek: () => _loadWeek(widget.repository.referenceWeek),
          onToday: () {
            setState(
              () => _selectedDay = widget.repository.referenceDate.weekday - 1,
            );
            _loadWeek(widget.repository.referenceWeek);
          },
        ),
      ],
    );
  }

  Future<void> _showWeekPicker() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: CampusColor.panel,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '选择周次',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: List.generate(widget.repository.weekCount, (index) {
                  final week = index + 1;
                  return ChoiceChip(
                    label: Text('第 $week 周'),
                    selected: week == _selectedWeek,
                    onSelected: (_) => Navigator.pop(context, week),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) _loadWeek(picked);
  }

  void _showLesson(Lesson lesson) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: CampusColor.panel,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lesson.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              _DetailRow(
                icon: Icons.schedule_outlined,
                label: '上课时间',
                value:
                    '${lesson.periods} · ${lesson.startsAt}–${lesson.endsAt}',
              ),
              const SizedBox(height: 13),
              _DetailRow(
                icon: Icons.location_on_outlined,
                label: '上课地点',
                value: lesson.place,
              ),
              const SizedBox(height: 13),
              _DetailRow(
                icon: Icons.person_outline,
                label: '授课教师',
                value: lesson.teacher,
              ),
              const SizedBox(height: 18),
              const Text(
                '演示课表',
                style: TextStyle(
                  color: CampusColor.pine,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader({
    required this.week,
    required this.total,
    required this.term,
    required this.onPrevious,
    required this.onNext,
    required this.onChoose,
  });
  final int week;
  final int total;
  final String term;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        term,
        style: const TextStyle(color: CampusColor.muted, fontSize: 13),
      ),
      const SizedBox(height: 11),
      Row(
        children: [
          IconButton.filledTonal(
            onPressed: week > 1 ? onPrevious : null,
            icon: const Icon(Icons.chevron_left_rounded),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onChoose,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              child: Row(
                children: [
                  Text(
                    week == 12 ? '第 $week 周' : '第 $week 周',
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 23),
                ],
              ),
            ),
          ),
          const Spacer(),
          Text(
            '$total 周',
            style: const TextStyle(color: CampusColor.muted, fontSize: 13),
          ),
          const SizedBox(width: 7),
          IconButton.filledTonal(
            onPressed: week < total ? onNext : null,
            icon: const Icon(Icons.chevron_right_rounded),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    ],
  );
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.week,
    required this.dayNames,
    required this.selectedDay,
    required this.isToday,
    required this.onSelect,
  });
  final TimetableWeek week;
  final List<String> dayNames;
  final int? selectedDay;
  final bool Function(DateTime) isToday;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: List.generate(7, (index) {
      final date = week.dateAt(index);
      final selected = selectedDay == index;
      final today = isToday(date);
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label:
              '${dayNames[index]}，${date.month}月${date.day}日${today ? '，今天' : ''}，${week.lessonsAt(index).length} 节课程',
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onSelect(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: selected ? CampusColor.pine : CampusColor.panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? CampusColor.pine : CampusColor.line,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    dayNames[index],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected ? CampusColor.panel : CampusColor.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: selected ? CampusColor.panel : CampusColor.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? CampusColor.sun
                          : today
                          ? CampusColor.pine
                          : week.lessonsAt(index).isNotEmpty
                          ? CampusColor.line
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }),
  );
}

class _TodayHeading extends StatelessWidget {
  const _TodayHeading({
    required this.dateLabel,
    required this.dayName,
    required this.count,
  });
  final String dateLabel;
  final String dayName;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$dateLabel · $dayName',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              count == 0 ? '今天没有安排课程' : '今天安排了 $count 节课程',
              style: const TextStyle(color: CampusColor.muted, fontSize: 12),
            ),
          ],
        ),
      ),
      if (count > 0)
        const Icon(Icons.wb_sunny_outlined, size: 19, color: CampusColor.pine),
    ],
  );
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.onTap});
  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = lesson.practice ? CampusColor.clay : CampusColor.moss;
    return Material(
      color: CampusColor.panel,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 59,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  children: [
                    Text(
                      lesson.startsAt,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: CampusColor.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lesson.endsAt,
                      style: const TextStyle(
                        fontSize: 11,
                        color: CampusColor.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: CampusColor.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: CampusColor.muted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            lesson.place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: CampusColor.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.menu_book_outlined,
                          size: 14,
                          color: CampusColor.muted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${lesson.periods} · ${lesson.teacher}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: CampusColor.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 3),
              const Icon(
                Icons.chevron_right_rounded,
                color: CampusColor.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreeDay extends StatelessWidget {
  const _FreeDay({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: CampusColor.moss,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.spa_outlined,
              color: CampusColor.pine,
              size: 31,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '今天没有课程',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${date.month}月${date.day}日，给自己留一点自在时间',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: CampusColor.muted),
          ),
        ],
      ),
    ),
  );
}

class _PickDayEmpty extends StatelessWidget {
  const _PickDayEmpty();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.touch_app_outlined, color: CampusColor.pine, size: 34),
          SizedBox(height: 12),
          Text(
            '选择一天查看课程',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 5),
          Text(
            '点上方日期，即可浏览当天安排',
            style: TextStyle(fontSize: 13, color: CampusColor.muted),
          ),
        ],
      ),
    ),
  );
}

class _WeekFooter extends StatelessWidget {
  const _WeekFooter({required this.onCurrentWeek, required this.onToday});
  final VoidCallback onCurrentWeek;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      20,
      11,
      20,
      11 + MediaQuery.paddingOf(context).bottom,
    ),
    decoration: const BoxDecoration(
      color: CampusColor.panel,
      border: Border(top: BorderSide(color: CampusColor.line)),
    ),
    child: Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onToday,
            icon: const Icon(Icons.today_outlined, size: 18),
            label: const Text('回到今天'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 46),
              foregroundColor: CampusColor.pine,
              side: const BorderSide(color: CampusColor.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: FilledButton.icon(
            onPressed: onCurrentWeek,
            icon: const Icon(Icons.calendar_view_week_outlined, size: 18),
            label: const Text('当前周'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
          ),
        ),
      ],
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 19, color: CampusColor.pine),
      const SizedBox(width: 11),
      SizedBox(
        width: 73,
        child: Text(
          label,
          style: const TextStyle(color: CampusColor.muted, fontSize: 13),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(
            color: CampusColor.ink,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}
