import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'ipv4_http_client.dart';
import 'timetable_data.dart';

/// Maps the observed personal-timetable JSON shape to the app's lesson model.
class HzuTimetableParser {
  const HzuTimetableParser();

  TimetableWeek parse(Map<String, dynamic> json, {required DateTime monday}) {
    final rawLessons = json['kbList'];
    if (rawLessons is! List) {
      throw const FormatException('课表响应缺少 kbList 课程列表。');
    }

    final days = <int, List<Lesson>>{};
    for (final raw in rawLessons) {
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final weekday = _asInt(item['xqj']);
      final bounds = _periodBounds(item);
      final first = bounds?.$1 ?? _asInt(item['jcs']);
      final last =
          bounds?.$2 ??
          _asInt(item['jce']) ??
          (first == null ? null : first + (_asInt(item['zxs']) ?? 1) - 1);
      if (weekday == null || weekday < 1 || weekday > 7 || first == null) {
        continue;
      }

      final startPeriod = first.clamp(1, 99);
      final endPeriod = (last ?? first).clamp(startPeriod, 99);
      final times = _periodTime(startPeriod, endPeriod);
      days
          .putIfAbsent(weekday - 1, () => [])
          .add(
            Lesson(
              name: _asText(item['kcmc'], fallback: '未命名课程'),
              place: _asText(item['cdmc'], fallback: '地点待定'),
              teacher: _asText(item['xm'], fallback: '教师待定'),
              firstPeriod: startPeriod,
              lastPeriod: endPeriod,
              startsAt: times.$1,
              endsAt: times.$2,
              practice: _asText(item['kclbmc']).contains('实践'),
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
      weekdays:
          sectionNames?.map(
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
    final values = matches.map((match) => int.parse(match.group(0)!)).toList();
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

  static (String, String) _periodTime(int first, int last) {
    final start = first == 1
        ? '08:00'
        : first <= 2
        ? '08:55'
        : first <= 4
        ? '10:00'
        : first <= 6
        ? '14:30'
        : first <= 8
        ? '16:25'
        : '19:30';
    final end = last <= 2
        ? '09:40'
        : last <= 4
        ? '11:40'
        : last <= 6
        ? '16:10'
        : last <= 8
        ? '18:10'
        : '21:15';
    return (start, end);
  }
}

/// Timetable API client for the HTTP origin observed in the supplied HAR.
///
/// The server issues session cookies after an HTTP CAS ticket exchange.
class HzuTimetableApi {
  HzuTimetableApi({
    required this.baseUri,
    http.Client? client,
    HzuTimetableParser parser = const HzuTimetableParser(),
  }) : _client = client ?? createIpv4HttpClient(),
       _parser = parser {
    if (baseUri.scheme != 'http' ||
        baseUri.host != CampusAuthService.teachingHost ||
        baseUri.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        baseUri,
        'baseUri',
        'Expected the HAR-confirmed HTTP teaching-system origin.',
      );
    }
  }

  final Uri baseUri;
  final http.Client _client;
  final HzuTimetableParser _parser;
  final DateTime semesterMonday = DateTime(2026, 9, 7);
  final int semesterWeekCount = 18;
  bool _closed = false;

  Future<TimetableWeek> fetchWeek({
    required int week,
    required String sessionCookie,
    required String yearCode,
    required String semesterCode,
  }) async {
    if (week < 1 || week > semesterWeekCount) {
      throw RangeError.range(week, 1, semesterWeekCount, 'week');
    }
    if (sessionCookie.trim().isEmpty) {
      throw const AuthException('登录会话已过期，请重新登录。');
    }
    if (!_isAllowedBaseHost(baseUri.host)) {
      throw const AuthException('课表 API 主机不在已确认的教务服务范围内。');
    }

    final uri = baseUri.replace(
      path: '/jwglxt/kbcx/xskbcx_cxXsgrkb.html',
      queryParameters: const {'gnmkdm': 'N253508'},
    );
    final form = {
      'xnm': yearCode,
      'xqm': semesterCode,
      'kzlx': 'ck',
      'xsdm': '',
      'kclbdm': '',
      'kclxdm': '',
    };

    http.Response response;
    try {
      final request = http.Request('POST', uri)
        ..followRedirects = false
        ..headers.addAll({
          'Accept': 'application/json, text/javascript, */*; q=0.01',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          'X-Requested-With': 'XMLHttpRequest',
          'Cookie': sessionCookie,
          'Referer': baseUri.replace(path: '/jwglxt/').toString(),
        })
        ..bodyFields = form;
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 18));
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw const AuthException('获取课表失败，请检查网络后重试。');
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        response.statusCode == 302) {
      throw const AuthException('登录状态已失效，请重新登录后再查看课表。');
    }
    if (response.statusCode != 200) {
      throw AuthException('课表服务暂时不可用（${response.statusCode}）。');
    }
    if (!_isJson(response)) {
      throw const AuthException('课表服务返回非 JSON 页面，请确认登录状态。');
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const AuthException('课表数据格式异常，请稍后重试。');
    }
    if (decoded is! Map) {
      throw const AuthException('课表服务返回了无法识别的数据。');
    }

    final payload = Map<String, dynamic>.from(decoded);
    if (payload.containsKey('xsxx') && payload['xsxx'] == null) {
      throw const AuthException('登录状态已失效，请重新登录后再查看课表。');
    }
    if (payload['xsxx'] is! Map) {
      throw const AuthException('课表响应未认证：缺少个人校园信息。');
    }
    return _parser.parse(
      payload,
      monday: shiftDate(semesterMonday, (week - 1) * 7),
    );
  }

  bool _isAllowedBaseHost(String host) =>
      host == CampusAuthService.teachingHost;

  bool _isJson(http.Response response) {
    final contentType = response.headers['content-type'] ?? '';
    if (contentType.toLowerCase().contains('json')) return true;
    final prefix = utf8
        .decode(response.bodyBytes.take(64).toList(), allowMalformed: true)
        .trimLeft();
    return prefix.startsWith('{') || prefix.startsWith('[');
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _client.close();
  }
}
