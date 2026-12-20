import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_exception.dart';
import '../auth/campus_auth_service.dart';
import '../model/timetable_data.dart';
import '../net/http_clients.dart';
import 'timetable_parser.dart';

/// 教务个人课表 HTTP 客户端（明文教务主机）。
class HzuTimetableApi {
  HzuTimetableApi({
    Uri? baseUri,
    http.Client? client,
    HzuTimetableParser parser = const HzuTimetableParser(),
  })  : baseUri = baseUri ?? CampusAuthService.defaultTeachingBaseUri,
        _client = client ?? createPlainHttpClient(),
        _parser = parser {
    if (this.baseUri.scheme != 'http' ||
        this.baseUri.host != CampusAuthService.teachingHost ||
        this.baseUri.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        this.baseUri,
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

    late final http.Response response;
    try {
      final request = http.Request('POST', uri)
        ..followRedirects = false
        ..headers.addAll({
          ...browserHeaders,
          'Accept': 'application/json, text/javascript, */*; q=0.01',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          'X-Requested-With': 'XMLHttpRequest',
          'Cookie': sessionCookie,
          'Referer':
              '$baseUri/jwglxt/kbcx/xskbcx_cxXsgrkb.html?gnmkdm=N253508',
        })
        ..bodyFields = form;
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 18));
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

    late final dynamic decoded;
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
      week: week,
    );
  }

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
