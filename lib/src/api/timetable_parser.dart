import '../model/timetable_data.dart';
import 'week_pattern.dart';

/// 将教务个人课表 JSON 映射为 [TimetableWeek]。
///
/// 教务一次返回整学期课表，必须按 [zcd] 周次过滤。
class HzuTimetableParser {
  const HzuTimetableParser();

  TimetableWeek parse(
    Map<String, dynamic> json, {
    required DateTime monday,
    required int week,
  }) {
    final rawLessons = json['kbList'];
    if (rawLessons is! List) {
      throw const FormatException('课表响应缺少 kbList 课程列表。');
    }

    final days = <int, List<Lesson>>{};
    for (final raw in rawLessons) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final zcd = _asText(item['zcd']);
      if (!WeekPattern.includes(zcd.isEmpty ? null : zcd, week)) {
        continue;
      }
      final weekday = _asInt(item['xqj']);
      final bounds = _periodBounds(item);
      final first = bounds?.$1 ?? _asInt(item['jcs']);
      final last = bounds?.$2 ??
          _asInt(item['jce']) ??
          (first == null ? null : first + (_asInt(item['zxs']) ?? 1) - 1);
      if (weekday == null || weekday < 1 || weekday > 7 || first == null) {
        continue;
      }

      final startPeriod = first.clamp(1, 99);
      final endPeriod = (last ?? first).clamp(startPeriod, 99);
      final times = _periodTime(startPeriod, endPeriod);
      days.putIfAbsent(weekday - 1, () => []).add(
            Lesson(
              name: _asText(item['kcmc'], fallback: '未命名课程'),
              place: _asText(item['cdmc'], fallback: '地点待定'),
              teacher: _asText(item['xm'], fallback: '教师待定'),
              firstPeriod: startPeriod,
              lastPeriod: endPeriod,
              startsAt: times.$1,
              endsAt: times.$2,
              practice: _asText(item['kclbmc']).contains('实践'),
              weeksLabel: zcd.isEmpty ? null : zcd,
            ),
          );
    }

    for (final lessons in days.values) {
      lessons.sort((a, b) => a.firstPeriod.compareTo(b.firstPeriod));
    }

    final student = _asObject(json['xsxx']);
    final name = student?['XM'];
    final className = student?['BJMC'];
    final term = student?['XNMC'];
    final termSuffix = student?['XQMMC'];
    final sectionNames = _asObject(json['xqjmcMap']);

    return TimetableWeek(
      monday: monday,
      lessonsByDay: days,
      weekdays: sectionNames?.map(
            (key, value) => MapEntry(key, _asText(value, fallback: '周$key')),
          ) ??
          const {},
      studentName: name is String && name.trim().isNotEmpty ? name : null,
      className: className is String && className.trim().isNotEmpty
          ? className
          : null,
      termLabel: _joinTerm(term, termSuffix),
    );
  }

  static (int, int)? _periodBounds(Map<String, dynamic> item) {
    final raw = (item['jc'] ?? item['jcor'] ?? '').toString();
    final matches = RegExp(r'\d+').allMatches(raw).toList();
    if (matches.isEmpty) return null;
    final values = matches.map((m) => int.parse(m.group(0)!)).toList();
    if (values.length == 1) return (values.single, values.single);
    return (values.first, values.last);
  }

  static Map<String, dynamic>? _asObject(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static String _asText(Object? value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty || text == 'null' ? fallback : text;
  }

  static String? _joinTerm(Object? year, Object? semester) {
    final parts = [
      if (year is String && year.isNotEmpty) year,
      if (semester is String && semester.isNotEmpty) semester,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// 与左侧节次轴对齐：第 11 节到 21:20。
  static (String, String) _periodTime(int first, int last) {
    const starts = [
      '08:00', '08:50', '10:00', '10:50',
      '14:00', '14:50', '15:55', '16:45',
      '19:00', '19:50', '20:45',
    ];
    const ends = [
      '08:45', '09:35', '10:45', '11:35',
      '14:45', '15:35', '16:40', '17:30',
      '19:45', '20:35', '21:20',
    ];
    final start = starts[(first - 1).clamp(0, starts.length - 1)];
    final end = ends[(last - 1).clamp(0, ends.length - 1)];
    return (start, end);
  }
}
