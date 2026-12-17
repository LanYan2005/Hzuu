import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'hzu_service_factory.dart';
import 'timetable_api.dart';
import 'timetable_data.dart';
import 'credential_store.dart';

/// Holds a verified campus session and persists it in platform secure storage.
class TimetableSession implements TimetableRepository {
  TimetableSession({
    required this.serviceFactory,
    HzuTimetableApi? timetableApi,
    CampusAuthService? authService,
    CredentialStore? sessionStore,
  }) : authService = authService ?? serviceFactory.createAuthService(),
       _api = timetableApi ?? serviceFactory.createTimetableApi(),
       _sessionStore = sessionStore ?? CredentialStore();

  final HzuServiceFactory serviceFactory;
  final CampusAuthService authService;
  final HzuTimetableApi _api;

  String? _sessionCookie;
  String? _yearCode;
  String? _semesterCode;
  DateTime? _semesterStart;
  int? _semesterWeeks;
  String? _termLabel;
  TimetableWeek? _initialWeek;

  bool get isAuthenticated => _sessionCookie != null;
  final CredentialStore _sessionStore;

  Future<bool> restoreSession() async {
    final values = await _sessionStore.readSession();
    if (values == null) {
      await _sessionStore.clearSession();
      return false;
    }
    try {
      final start = DateTime.tryParse(values['campus_session_start']!);
      final weeks = int.tryParse(values['campus_session_weeks']!);
      if (start == null || weeks == null) throw const FormatException();
      installVerifiedSession(
        sessionCookie: values['campus_session_cookie']!,
        yearCode: values['campus_session_year']!,
        semesterCode: values['campus_session_semester']!,
        semesterStart: start,
        semesterWeeks: weeks,
        termLabel: values['campus_session_term']!,
      );
      final initial = await fetchWeek(referenceWeek);
      _initialWeek = initial;
      return true;
    } on AuthException catch (error) {
      if (_authenticationFailure(error)) {
        clear();
        await _sessionStore.clearSession();
        return false;
      }
      rethrow;
    } on FormatException {
      clear();
      await _sessionStore.clearSession();
      return false;
    } on ArgumentError {
      clear();
      await _sessionStore.clearSession();
      return false;
    }
  }

  bool _authenticationFailure(AuthException error) =>
      error.message.contains('登录状态已失效') ||
      error.message.contains('非 JSON 页面') ||
      error.message.contains('未认证') ||
      error.message.contains('登录会话已过期');

  Future<void> signIn({
    required String account,
    required String password,
    String captcha = '',
  }) async {
    await authService.signIn(
      account: account,
      password: password,
      captcha: captcha,
    );
    final cookie = authService.sessionCookie;
    final year = authService.yearCode;
    final semester = authService.semesterCode;
    if (cookie == null || year == null || semester == null) {
      throw const AuthException('登录响应未建立完整教务会话。');
    }
    installVerifiedSession(
      sessionCookie: cookie,
      yearCode: year,
      semesterCode: semester,
      semesterStart: DateTime(2026, 9, 7),
      semesterWeeks: 18,
      termLabel: '$year–$semester 学年学期',
    );
    _initialWeek = authService.initialWeek;
    await _sessionStore.saveSession(
      cookie: cookie,
      yearCode: year,
      semesterCode: semester,
      semesterStart: DateTime(2026, 9, 7),
      semesterWeeks: 18,
      termLabel: '$year–$semester 学年学期',
    );
  }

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
        !RegExp(
          r'(?:^|;\s*)JSESSIONID=[^;\s]+',
          caseSensitive: false,
        ).hasMatch(sessionCookie) ||
        RegExp(
          r'(?:CASTGC|ticket|verify)=[^;\s]+',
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
    final initial = _initialWeek;
    if (initial != null && week == referenceWeek) {
      _initialWeek = null;
      return initial;
    }
    final cookie = _sessionCookie;
    final year = _yearCode;
    final semester = _semesterCode;
    final start = _semesterStart;
    if (cookie == null || year == null || semester == null || start == null) {
      throw const AuthException('尚未登录教务系统，请使用校园账号重新登录。');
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
    _sessionStore.clearSession();
    _sessionCookie = null;
    _initialWeek = null;
    _yearCode = null;
    _semesterCode = null;
    _semesterStart = null;
    _semesterWeeks = null;
    _termLabel = null;
  }

  void dispose() {
    _sessionCookie = null;
    _initialWeek = null;
    _yearCode = null;
    _semesterCode = null;
    _semesterStart = null;
    _semesterWeeks = null;
    _termLabel = null;
    authService.close();
    _api.close();
  }
}
