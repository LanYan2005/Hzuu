import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CredentialStore {
  CredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accountKey = 'campus_account';
  static const _passwordKey = 'campus_password';
  static const _sessionCookieKey = 'campus_session_cookie';
  static const _yearCodeKey = 'campus_session_year';
  static const _semesterCodeKey = 'campus_session_semester';
  static const _semesterStartKey = 'campus_session_start';
  static const _semesterWeeksKey = 'campus_session_weeks';
  static const _termLabelKey = 'campus_session_term';

  static const sessionKeys = [
    _sessionCookieKey,
    _yearCodeKey,
    _semesterCodeKey,
    _semesterStartKey,
    _semesterWeeksKey,
    _termLabelKey,
  ];

  Future<Map<String, String>?> readSession() async {
    final values = <String, String>{};
    for (final key in sessionKeys) {
      final value = await _storage.read(key: key);
      if (value == null || value.isEmpty) return null;
      values[key] = value;
    }
    return values;
  }

  Future<void> saveSession({
    required String cookie,
    required String yearCode,
    required String semesterCode,
    required DateTime semesterStart,
    required int semesterWeeks,
    required String termLabel,
  }) async {
    final values = {
      _sessionCookieKey: cookie,
      _yearCodeKey: yearCode,
      _semesterCodeKey: semesterCode,
      _semesterStartKey: semesterStart.toIso8601String(),
      _semesterWeeksKey: semesterWeeks.toString(),
      _termLabelKey: termLabel,
    };
    for (final entry in values.entries) {
      await _storage.write(key: entry.key, value: entry.value);
    }
  }

  Future<void> clearSession() async {
    for (final key in sessionKeys) {
      await _storage.delete(key: key);
    }
  }

  final FlutterSecureStorage _storage;

  Future<(String account, String password)?> read() async {
    final account = await _storage.read(key: _accountKey);
    final password = await _storage.read(key: _passwordKey);
    if (account == null || password == null) return null;
    return (account, password);
  }

  Future<void> save({required String account, required String password}) async {
    await _storage.write(key: _accountKey, value: account);
    await _storage.write(key: _passwordKey, value: password);
  }

  Future<void> clear() async {
    await _storage.delete(key: _accountKey);
    await _storage.delete(key: _passwordKey);
  }
}
