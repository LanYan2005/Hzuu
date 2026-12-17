import 'package:flutter/cupertino.dart';

import 'campus_theme.dart';
import 'timetable_data.dart';
import 'timetable_session.dart';

class CampusHome extends StatefulWidget {
  const CampusHome({
    super.key,
    required this.onOpenTimetable,
    required this.onSignOut,
    this.session,
  });

  final VoidCallback onOpenTimetable;
  final VoidCallback onSignOut;
  final TimetableSession? session;

  @override
  State<CampusHome> createState() => _CampusHomeState();
}

class _CampusHomeState extends State<CampusHome> {
  TimetableWeek? _previewWeek;
  String? _previewTerm;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    final session = widget.session;
    if (session == null) return;
    try {
      final week = await session.fetchWeek(session.referenceWeek);
      if (mounted) {
        setState(() {
          _previewWeek = week;
          final term = week.termLabel;
          if (term != null && term.isNotEmpty) _previewTerm = term;
        });
      }
    } catch (_) {
      // 预览失败不打扰门面页；课表页有完整的重试界面。
    }
  }

  int get _todayIndex => DateTime.now().weekday - 1;

  /// 今天还没开始/还没结束的最近一节课（按开始时间 HH:mm 比较）。
  Lesson? _upcomingLesson(List<Lesson> lessons) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    int? minutesOf(String hhmm) {
      final parts = hhmm.split(':');
      if (parts.length != 2) return null;
      final hh = int.tryParse(parts[0]);
      final mm = int.tryParse(parts[1]);
      if (hh == null || mm == null) return null;
      return hh * 60 + mm;
    }

    for (final lesson in lessons) {
      final end = minutesOf(lesson.endsAt);
      if (end != null && end > nowMinutes) return lesson; // 进行中或未开始。
    }
    return null;
  }

  List<Lesson> get _todayLessons {
    final week = _previewWeek;
    if (week == null) return const [];
    final index = _todayIndex.clamp(0, 6);
    final lessons = week.lessonsAt(index);
    // 预览周与当前周错位时，仅用日期判断今天是否在周内。
    final today = DateTime.now();
    for (var day = 0; day < 7; day++) {
      final date = week.dateAt(day);
      if (date.year == today.year &&
          date.month == today.month &&
          date.day == today.day) {
        return week.lessonsAt(day);
      }
    }
    return lessons;
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('退出校园账号？'),
        content: const Text('退出后需要重新登录才能查看个人课表。'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('退出登录'),
          ),
        ],
      ),
    );
    if (context.mounted && confirmed == true) widget.onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final brand = CampusColors.resolve(context, CampusColors.brand);
    final now = DateTime.now();
    final weekday = const [
      '周一',
      '周二',
      '周三',
      '周四',
      '周五',
      '周六',
      '周日',
    ][now.weekday - 1];
    final lessons = _todayLessons;
    final next = _upcomingLesson(lessons);
    return CupertinoPageScaffold(
      backgroundColor: CampusColors.resolve(context, CampusColors.background),
      navigationBar: CupertinoNavigationBar(
        middle: const Text('贺州学院'),
        backgroundColor: CampusColors.bar(context),
        automaticallyImplyLeading: false,
      ),
      child: SafeArea(
        child: CampusContent(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              CampusHeading(
                '${now.month}月${now.day}日 · $weekday',
              ),
              const SizedBox(height: 6),
              Text(
                '共 ${lessons.length} 门课'
                '${next != null ? ' · 下一门 ${next.startsAt} ${next.name}' : ''}',
                style: TextStyle(color: muted, fontSize: 15),
              ),
              const SizedBox(height: 24),
              // 门面：本周课表入口，课程色点直接预览今天密度。
              _TimetableEntryCard(
                onTap: widget.onOpenTimetable,
                weekLabel:
                    '第 ${widget.session?.referenceWeek ?? ''} 周'
                    '${_previewTerm != null ? ' · $_previewTerm' : ''}',
                lessons: lessons,
                brand: brand,
                ink: ink,
                muted: muted,
              ),
              const SizedBox(height: 28),
              _GroupLabel('账号'),
              CampusCard(
                child: CupertinoButton(
                  onPressed: () => _confirmSignOut(context),
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Text(
                    '退出登录',
                    style: TextStyle(
                      color: CampusColors.resolve(context, CampusColors.red),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Center(
                child: Text(
                  '贺州学院 · 校园课程工具',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 课表入口卡：左侧品牌印记，右侧今天课程色点纵览，点击进入课表。
class _TimetableEntryCard extends StatelessWidget {
  const _TimetableEntryCard({
    required this.onTap,
    required this.weekLabel,
    required this.lessons,
    required this.brand,
    required this.ink,
    required this.muted,
  });

  final VoidCallback onTap;
  final String weekLabel;
  final List<Lesson> lessons;
  final Color brand;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) => CampusCard(
    child: CupertinoButton(
      onPressed: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CampusMark(size: 52),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '个人课表',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  weekLabel,
                  style: TextStyle(color: brand, fontSize: 13),
                ),
                const SizedBox(height: 10),
                _TodayDots(lessons: lessons, muted: muted),
                const SizedBox(height: 6),
                Text(
                  lessons.isEmpty ? '今天没有课程安排' : '点击查看本周课程安排',
                  style: TextStyle(color: muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(CupertinoIcons.chevron_right, size: 16, color: muted),
        ],
      ),
    ),
  );
}

/// 今日课程色点列：每门课一粒稳定色点，无课时显示休息文案。
class _TodayDots extends StatelessWidget {
  const _TodayDots({required this.lessons, required this.muted});

  final List<Lesson> lessons;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    if (lessons.isEmpty) {
      return Text(
        '今天无课，休息一下',
        style: TextStyle(color: muted, fontSize: 12),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final lesson in lessons.take(8))
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: CoursePalette.of(context, lesson.name),
              shape: BoxShape.circle,
            ),
          ),
        if (lessons.length > 8)
          Text(
            '+${lessons.length - 8}',
            style: TextStyle(color: muted, fontSize: 11),
          ),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Semantics(
      header: true,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: CampusColors.resolve(context, CampusColors.muted),
        ),
      ),
    ),
  );
}
