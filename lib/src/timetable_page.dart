import 'package:flutter/cupertino.dart';

import 'auth_service.dart';
import 'campus_theme.dart';
import 'timetable_data.dart';

const _weekdayNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
const _tabular = [FontFeature.tabularFigures()];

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
  late int _day;
  late Future<TimetableWeek> _schedule;
  String? _serverTerm;

  @override
  void initState() {
    super.initState();
    _week = widget.repository.referenceWeek;
    _day = widget.repository.referenceDate.weekday - 1;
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

  void _loadWeek(int week, {int? day}) {
    if (week < 1 || week > widget.repository.weekCount) return;
    setState(() {
      _week = week;
      if (day != null) _day = day;
      _fetchWeek();
    });
  }

  String _dayName(TimetableWeek week, int day) =>
      week.weekdays['${day + 1}'] ?? _weekdayNames[day];

  @override
  Widget build(BuildContext context) {
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final line = CampusColors.resolve(context, CampusColors.line);
    final reference = widget.repository.referenceDate;
    final current = widget.repository.referenceWeek;
    return CupertinoPageScaffold(
      backgroundColor: CampusColors.resolve(context, CampusColors.background),
      navigationBar: CupertinoNavigationBar(
        leading: widget.onBack == null
            ? null
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: widget.onBack,
                child: const Text('校园服务'),
              ),
        middle: const Text('个人课表'),
        backgroundColor: CampusColors.bar(context),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: CampusContent(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    const CampusHeading('课程安排'),
                    const SizedBox(height: 5),
                    Text(
                      _serverTerm ?? widget.repository.termLabel,
                      style: TextStyle(color: muted, fontSize: 14),
                    ),
                    const SizedBox(height: 20),
                    CampusCard(
                      child: Row(
                        children: [
                          _NavButton(
                            label: '上一周',
                            icon: CupertinoIcons.chevron_left,
                            onPressed: _week > 1
                                ? () => _loadWeek(_week - 1)
                                : null,
                          ),
                          Expanded(
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              onPressed: _chooseWeek,
                              child: Column(
                                children: [
                                  Text(
                                    '第 $_week 周',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: ink,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: _tabular,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '选择周次 · 共 ${widget.repository.weekCount} 周',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _NavButton(
                            label: '下一周',
                            icon: CupertinoIcons.chevron_right,
                            onPressed: _week < widget.repository.weekCount
                                ? () => _loadWeek(_week + 1)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    FutureBuilder<TimetableWeek>(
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
                              if (error is AuthException &&
                                  message.contains('失效'))
                                CupertinoButton(
                                  onPressed: widget.onSignOut,
                                  child: const Text('重新登录'),
                                ),
                            ],
                          );
                        }
                        return _weekContent(snapshot.data!, reference);
                      },
                    ),
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: CampusColors.resolve(context, CampusColors.surface),
                border: Border(top: BorderSide(color: line, width: 0)),
              ),
              child: SafeArea(
                top: false,
                child: CampusContent(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            onPressed: () => _loadWeek(current),
                            child: const Text(
                              '当前周',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        Expanded(
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            onPressed: () =>
                                _loadWeek(current, day: reference.weekday - 1),
                            child: const Text(
                              '回到今天',
                              textAlign: TextAlign.center,
                            ),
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

  Widget _weekContent(TimetableWeek week, DateTime reference) {
    final selectedDate = week.dateAt(_day);
    final lessons = week.lessonsAt(_day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WeekStrip(
          week: week,
          selected: _day,
          today: reference,
          dayNames: List.generate(7, (day) => _dayName(week, day)),
          onSelect: (day) => setState(() => _day = day),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            header: true,
            child: Text(
              '${selectedDate.month}月${selectedDate.day}日 · ${_dayName(week, _day)}  ·  ${lessons.length} 门课',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (lessons.isEmpty)
          const _ScheduleState(
            title: '当天没有课程',
            message: '可选择上方其他日期查看安排。',
            indicator: Icon(CupertinoIcons.calendar),
          )
        else
          for (final lesson in lessons)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LessonCard(
                lesson: lesson,
                onTap: () => _showLesson(lesson),
              ),
            ),
      ],
    );
  }

  Future<void> _chooseWeek() async {
    final selected = await showCupertinoModalPopup<int>(
      context: context,
      semanticsDismissible: true,
      builder: (context) => _ScheduleSheet(
        title: '选择周次',
        scrollController: ScrollController(
          initialScrollOffset: (_week - 1) * 52,
        ),
        children: [
          for (var week = 1; week <= widget.repository.weekCount; week++)
            CupertinoButton(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onPressed: () => Navigator.pop(context, week),
              child: Row(
                children: [
                  Expanded(child: Text('第 $week 周')),
                  if (week == _week)
                    const Icon(CupertinoIcons.check_mark, semanticLabel: '已选'),
                ],
              ),
            ),
        ],
      ),
    );
    if (mounted && selected != null) _loadWeek(selected);
  }

  void _showLesson(Lesson lesson) {
    showCupertinoModalPopup<void>(
      context: context,
      semanticsDismissible: true,
      builder: (context) => _ScheduleSheet(
        title: lesson.name,
        children: [
          _CourseDetail('上课时间', '${lesson.startsAt}–${lesson.endsAt}'),
          _CourseDetail('节次', lesson.periods),
          _CourseDetail('上课地点', lesson.place),
          _CourseDetail('授课教师', lesson.teacher),
          if (lesson.practice) const _CourseDetail('课程类别', '实践课'),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.label, required this.icon, this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: const EdgeInsets.all(12),
    onPressed: onPressed,
    child: Icon(icon, size: 18, semanticLabel: label),
  );
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.week,
    required this.selected,
    required this.today,
    required this.dayNames,
    required this.onSelect,
  });
  final TimetableWeek week;
  final int selected;
  final DateTime today;
  final List<String> dayNames;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => CampusCard(
    padding: const EdgeInsets.all(4),
    child: LayoutBuilder(
      builder: (context, box) {
        final labelWidth = MediaQuery.textScalerOf(context).scale(30) + 10;
        final horizontal =
            box.maxWidth >= 7 * (labelWidth > 44 ? labelWidth : 44);
        final width = box.maxWidth / (horizontal ? 7 : 4);
        return Wrap(
          children: List.generate(7, (index) {
            final date = week.dateAt(index);
            final isToday =
                date.year == today.year &&
                date.month == today.month &&
                date.day == today.day;
            final count = week.lessonsAt(index).length;
            final active = selected == index;
            final blue = CampusColors.resolve(context, CampusColors.blue);
            final muted = CampusColors.resolve(context, CampusColors.muted);
            final ink = CampusColors.resolve(context, CampusColors.ink);
            final foreground = active ? CupertinoColors.white : ink;
            return SizedBox(
              width: width - 0.01,
              child: Semantics(
                selected: active,
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 2,
                  ),
                  color: active ? CampusColors.actionFill : null,
                  borderRadius: BorderRadius.circular(14),
                  onPressed: () => onSelect(index),
                  child: Semantics(
                    label:
                        '${dayNames[index]}，${date.month}月${date.day}日${isToday ? '，今天' : ''}，$count 门课',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Text(
                          dayNames[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: active ? foreground : muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            fontSize: 17,
                            color: foreground,
                            fontFeatures: _tabular,
                            fontWeight: isToday || active
                                ? FontWeight.w700
                                : FontWeight.w500,
                            decoration: isToday
                                ? TextDecoration.underline
                                : null,
                            decorationColor: active ? foreground : blue,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: count == 0
                                ? CupertinoColors.transparent
                                : active
                                ? foreground
                                : blue,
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
      },
    ),
  );
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.onTap});
  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final accent = CampusColors.resolve(
      context,
      lesson.practice ? CampusColors.green : CampusColors.blue,
    );
    return CampusCard(
      child: CupertinoButton(
        padding: const EdgeInsets.all(14),
        onPressed: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${lesson.startsAt}–${lesson.endsAt}  ·  ${lesson.periods}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFeatures: _tabular,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    lesson.name,
                    style: TextStyle(
                      color: ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${lesson.place} · ${lesson.teacher}',
                    style: TextStyle(color: muted, fontSize: 14, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(CupertinoIcons.chevron_right, size: 16, color: muted),
          ],
        ),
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
  Widget build(BuildContext context) => CampusCard(
    padding: const EdgeInsets.all(20),
    child: Column(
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
                    color: CampusColors.resolve(context, CampusColors.muted),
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
  );
}

class _ScheduleSheet extends StatefulWidget {
  const _ScheduleSheet({
    required this.title,
    required this.children,
    this.scrollController,
  });
  final String title;
  final List<Widget> children;
  final ScrollController? scrollController;

  @override
  State<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<_ScheduleSheet> {
  @override
  void dispose() {
    widget.scrollController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: false,
    child: Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(context).height * .78,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: CampusColors.resolve(context, CampusColors.background),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: ListView(
              shrinkWrap: true,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Semantics(
                          header: true,
                          child: Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    CupertinoButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('完成'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FlexibleSheetList(
                  controller: widget.scrollController,
                  children: widget.children,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class FlexibleSheetList extends StatelessWidget {
  const FlexibleSheetList({
    super.key,
    required this.controller,
    required this.children,
  });
  final ScrollController? controller;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CampusCard(
    child: controller == null
        ? Column(children: children)
        : SizedBox(
            height: MediaQuery.sizeOf(context).height * .45,
            child: ListView(controller: controller, children: children),
          ),
  );
}

class _CourseDetail extends StatelessWidget {
  const _CourseDetail(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            color: CampusColors.resolve(context, CampusColors.muted),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );
}
