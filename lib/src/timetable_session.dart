import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'hzu_service_factory.dart';
import 'timetable_api.dart';
import 'timetable_data.dart';

/// Stores native session metadata and cookies in memory only.
class TimetableSession implements TimetableRepository {
  TimetableSession({
    required this.serviceFactory,
    HzuTimetableApi? timetableApi,
  }) : authService = serviceFactory.createAuthService(),
       _api = timetableApi ?? serviceFactory.createTimetableApi();

  final HzuServiceFactory serviceFactory;
  final CampusAuthService authService;
  final HzuTimetableApi _api;

  String? _sessionCookie;
  String? _yearCode;
  String? _semesterCode;
  DateTime? _semesterStart;
  int? _semesterWeeks;
  String? _termLabel;

  bool get isAuthenticated => _sessionCookie != null;

  void installVerifiedSession({
    required String sessionCookie,
    required String yearCode,
    required String semesterCode,
    required DateTime semesterStart,
    required int semesterWeeks,
    required String termLabel,
  }) {
    if (sessionCookie.trim().isEmpty ||
        sessionCookie.contains('\r') ||
        sessionCookie.contains('\n') ||
        RegExp(
          r'(?:CASTGC|JSESSIONID|ticket|verify)=[^;\s]+',
          caseSensitive: false,
        ).hasMatch(sessionCookie) ||
        yearCode.trim().isEmpty ||
        semesterCode.trim().isEmpty ||
        semesterWeeks < 1) {
      throw ArgumentError('Invalid native session metadata.');
    }
    if (semesterStart.weekday != DateTime.monday) {
      throw ArgumentError.value(
        semesterStart,
        'semesterStart',
        'Must be Monday.',
      );
    }
    _sessionCookie = sessionCookie;
    _yearCode = yearCode;
    _semesterCode = semesterCode;
    _semesterStart = DateUtils.dateOnly(semesterStart);
    _semesterWeeks = semesterWeeks;
    _termLabel = termLabel;
  }

  @override
  DateTime get referenceDate => DateUtils.dateOnly(DateTime.now());

  @override
  String get termLabel => _termLabel ?? '尚未登录教务系统';

  @override
  int get referenceWeek {
    final start = _semesterStart;
    if (start == null) return 1;
    return ((referenceDate.difference(start).inDays ~/ 7) + 1).clamp(
      1,
      _semesterWeeks ?? 1,
    );
  }

  @override
  int get weekCount => _semesterWeeks ?? 18;

  @override
  Future<TimetableWeek> fetchWeek(int week) async {
    final cookie = _sessionCookie;
    final year = _yearCode;
    final semester = _semesterCode;
    final start = _semesterStart;
    if (cookie == null || year == null || semester == null || start == null) {
      throw const AuthException(
        '尚未建立学校确认的 HTTPS 登录会话。当前抓包使用 HTTP 教务服务，无法在 Android/iOS 上安全请求个人课表。',
      );
    }
    final result = await _api.fetchWeek(
      week: week,
      sessionCookie: cookie,
      yearCode: year,
      semesterCode: semester,
    );
    return TimetableWeek(
      monday: shiftDate(start, (week - 1) * 7),
      lessonsByDay: result.lessonsByDay,
      studentName: result.studentName,
      className: result.className,
      termLabel: result.termLabel ?? termLabel,
      weekdays: result.weekdays,
    );
  }

  void clear() {
    _sessionCookie = null;
    _yearCode = null;
    _semesterCode = null;
    _semesterStart = null;
    _semesterWeeks = null;
    _termLabel = null;
  }

  void dispose() {
    clear();
    authService.close();
    _api.close();
  }
}
