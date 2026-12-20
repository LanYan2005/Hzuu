import '../model/timetable_data.dart';

enum LessonStatus { upcoming, ongoing, done }

int? minutesOf(String hhmm) {
  final parts = hhmm.split(':');
  if (parts.length != 2) return null;
  final hh = int.tryParse(parts[0]);
  final mm = int.tryParse(parts[1]);
  if (hh == null || mm == null) return null;
  return hh * 60 + mm;
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

List<Lesson> todayLessonsOf(TimetableWeek? week) {
  if (week == null) return const [];
  final today = _dateOnly(DateTime.now());
  for (var day = 0; day < 7; day++) {
    if (_dateOnly(week.dateAt(day)) == today) return week.lessonsAt(day);
  }
  return const [];
}

LessonStatus lessonStatus(Lesson lesson, [int? nowMinutes]) {
  final now = nowMinutes ??
      (DateTime.now().hour * 60 + DateTime.now().minute);
  final start = minutesOf(lesson.startsAt) ?? 0;
  final end = minutesOf(lesson.endsAt) ?? 0;
  if (now < start) return LessonStatus.upcoming;
  if (now < end) return LessonStatus.ongoing;
  return LessonStatus.done;
}

Lesson? upcomingLesson(List<Lesson> lessons) {
  final now = DateTime.now().hour * 60 + DateTime.now().minute;
  for (final lesson in lessons) {
    final end = minutesOf(lesson.endsAt);
    if (end != null && end > now) return lesson;
  }
  return null;
}

/// 今日课表摘要文案：有课 / 没课 / 已上完。
String todaySummaryLine(List<Lesson> lessons) {
  if (lessons.isEmpty) return '今天没有课程安排';
  final next = upcomingLesson(lessons);
  if (next == null) return '今日课已上完 · 共 ${lessons.length} 节';
  return '共 ${lessons.length} 节课 · 下一节 ${next.startsAt} ${next.name}';
}

String todayStatusTitle(List<Lesson> lessons) {
  if (lessons.isEmpty) return '今日无课';
  return upcomingLesson(lessons) == null ? '今日课已上完' : '今日还有课';
}

class CourseSummary {
  const CourseSummary({
    required this.name,
    required this.teacher,
    required this.places,
    required this.practice,
    required this.periodsLabel,
  });

  final String name;
  final String teacher;
  final List<String> places;
  final bool practice;
  final String periodsLabel;
}

List<CourseSummary> aggregateCourses(TimetableWeek? week) {
  if (week == null) return const [];
  final map = <String, List<Lesson>>{};
  for (var day = 0; day < 7; day++) {
    for (final lesson in week.lessonsAt(day)) {
      map.putIfAbsent(lesson.name, () => []).add(lesson);
    }
  }
  final result = <CourseSummary>[];
  for (final entry in map.entries) {
    final lessons = entry.value;
    final teacher = lessons
        .map((e) => e.teacher)
        .firstWhere((e) => e.isNotEmpty, orElse: () => '教师待定');
    final places = lessons
        .map((e) => e.place)
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    final practice = lessons.any((e) => e.practice);
    final periodBits = lessons
        .map((e) => e.periods)
        .toSet()
        .take(3)
        .join(' · ');
    result.add(CourseSummary(
      name: entry.key,
      teacher: teacher,
      places: places,
      practice: practice,
      periodsLabel: periodBits.isEmpty ? '节次见周课表' : periodBits,
    ));
  }
  result.sort((a, b) => a.name.compareTo(b.name));
  return result;
}
