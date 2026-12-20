import 'package:flutter/material.dart';

import '../api/timetable_api.dart';
import '../auth/auth_exception.dart';
import '../auth/campus_auth_service.dart';
import '../model/campus_models.dart';
import '../model/timetable_data.dart';
import '../api/notice_api.dart';
import '../api/grade_api.dart';
import '../api/exam_api.dart';
import '../api/empty_room_api.dart';
import '../store/credential_store.dart';

/// 已验证的教务会话：登录、恢复、取课表。
class TimetableSession implements TimetableRepository {
  TimetableSession({
    CampusAuthService? authService,
    HzuTimetableApi? timetableApi,
    NoticeApi? noticeApi,
    GradeApi? gradeApi,
    ExamApi? examApi,
    EmptyRoomApi? emptyRoomApi,
    CredentialStore? sessionStore,
  })  : authService = authService ?? CampusAuthService(),
          _api = timetableApi ?? HzuTimetableApi(),
          _noticeApi = noticeApi ?? NoticeApi(),
          _gradeApi = gradeApi ?? GradeApi(),
          _examApi = examApi ?? ExamApi(),
          _emptyRoomApi = emptyRoomApi ?? EmptyRoomApi(),
          _sessionStore = sessionStore ?? CredentialStore();

  final CampusAuthService authService;
  final HzuTimetableApi _api;
  final NoticeApi _noticeApi;
  final GradeApi _gradeApi;
  final ExamApi _examApi;
  final EmptyRoomApi _emptyRoomApi;
  final CredentialStore _sessionStore;

  String? _sessionCookie;
  String? _yearCode;
  String? _semesterCode;
  DateTime? _semesterStart;
  int? _semesterWeeks;
  String? _termLabel;
  TimetableWeek? _initialWeek;

  bool get isAuthenticated => _sessionCookie != null;

  String? get sessionCookie => _sessionCookie;
  String? get yearCode => _yearCode;
  String? get semesterCode => _semesterCode;

  Future<bool> restoreSession() async {
    final prefs = await _sessionStore.readPrefs();
    if (!prefs.$2) {
      // 未勾选「保持登录状态」：不恢复会话。
      await _sessionStore.clearSession();
      return false;
    }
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
      _initialWeek = await fetchWeek(referenceWeek);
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
    bool persistSession = true,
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
    final start = DateTime(2026, 9, 7);
    final label = '$year–$semester 学年学期';
    installVerifiedSession(
      sessionCookie: cookie,
      yearCode: year,
      semesterCode: semester,
      semesterStart: start,
      semesterWeeks: 18,
      termLabel: label,
    );
    _initialWeek = authService.initialWeek;
    if (persistSession) {
      await _sessionStore.saveSession(
        cookie: cookie,
        yearCode: year,
        semesterCode: semester,
        semesterStart: start,
        semesterWeeks: 18,
        termLabel: label,
      );
    } else {
      // 不保持登录：本次可用，但下次冷启动不恢复。
      await _sessionStore.clearSession();
    }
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


  Future<NoticePage> fetchNotices({int page = 1, int pageSize = 20}) async {
    final cookie = _requireCookie();
    return _noticeApi.fetchNotices(
      sessionCookie: cookie,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<GradePage> fetchGrades({bool previousYear = false}) async {
    final cookie = _requireCookie();
    return _gradeApi.fetchGrades(
      sessionCookie: cookie,
      yearCode: _yearCode!,
      semesterCode: _semesterCode!,
      previousYear: previousYear,
    );
  }

  Future<ExamPage> fetchExams({bool previousYear = false}) async {
    final cookie = _requireCookie();
    return _examApi.fetchExams(
      sessionCookie: cookie,
      yearCode: _yearCode!,
      semesterCode: _semesterCode!,
      previousYear: previousYear,
    );
  }

  Future<EmptyRoomPage> fetchEmptyRooms(EmptyRoomQuery query) async {
    final cookie = _requireCookie();
    return _emptyRoomApi.fetchEmptyRooms(
      sessionCookie: cookie,
      yearCode: _yearCode!,
      semesterCode: _semesterCode!,
      query: query,
    );
  }

  String _requireCookie() {
    final cookie = _sessionCookie;
    if (cookie == null || _yearCode == null || _semesterCode == null) {
      throw const AuthException('尚未登录教务系统，请使用校园账号重新登录。');
    }
    return cookie;
  }

  Future<void> signOut() async {
    clear();
    // 只清会话；账号密码由「记住密码」偏好决定是否保留。
    await _sessionStore.clearSession();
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
    _noticeApi.close();
    _gradeApi.close();
    _examApi.close();
    _emptyRoomApi.close();
  }
}
