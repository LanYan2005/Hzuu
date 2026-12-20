import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CredentialStore {
  CredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accountKey = 'campus_account';
  static const _passwordKey = 'campus_password';
  static const _rememberPasswordKey = 'campus_remember_password';
  static const _keepLoggedInKey = 'campus_keep_logged_in';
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

  final FlutterSecureStorage _storage;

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

  Future<(bool rememberPassword, bool keepLoggedIn)> readPrefs() async {
    final remember = await _storage.read(key: _rememberPasswordKey);
    final keep = await _storage.read(key: _keepLoggedInKey);
    return (
      remember != '0', // 默认开启记住密码
      keep != '0', // 默认开启保持登录
    );
  }

  Future<void> savePrefs({
    required bool rememberPassword,
    required bool keepLoggedIn,
  }) async {
    await _storage.write(
      key: _rememberPasswordKey,
      value: rememberPassword ? '1' : '0',
    );
    await _storage.write(
      key: _keepLoggedInKey,
      value: keepLoggedIn ? '1' : '0',
    );
  }

  /// 读取已保存账号；若勾选过记住密码则带上密码。
  Future<(String account, String password)?> read() async {
    final account = await _storage.read(key: _accountKey);
    if (account == null || account.isEmpty) return null;
    final password = await _storage.read(key: _passwordKey) ?? '';
    return (account, password);
  }

  Future<void> saveCredentials({
    required String account,
    required String password,
    required bool rememberPassword,
  }) async {
    if (!rememberPassword) {
      await clearCredentials();
      return;
    }
    await _storage.write(key: _accountKey, value: account);
    await _storage.write(key: _passwordKey, value: password);
  }

  Future<void> clearCredentials() async {
    await _storage.delete(key: _accountKey);
    await _storage.delete(key: _passwordKey);
  }

  /// 兼容旧调用名。
  Future<void> save({required String account, required String password}) =>
      saveCredentials(
        account: account,
        password: password,
        rememberPassword: true,
      );

  Future<void> clear() => clearCredentials();
}
