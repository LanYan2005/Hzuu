import 'dart:async';

import 'package:http/http.dart' as http;

/// HTTPS login adapter for the school's CAS service.
///
/// The supplied HAR shows the CAS ticket redirecting to the teaching system
/// over HTTP. Credentials are never submitted until the school provides a
/// verified HTTPS native SSO handoff.
class CampusAuthService {
  const CampusAuthService({http.Client? client}) : _client = client;

  final http.Client? _client;
  static const loginUri = 'https://authserver.hzxy.edu.cn/authserver/login';

  Future<void> signIn({
    required String account,
    required String password,
  }) async {
    if (account.trim().isEmpty || password.isEmpty) {
      throw const AuthException('请输入校园账号和密码。');
    }

    if (_client != null) {
      try {
        final request = http.Request('GET', Uri.parse(loginUri))
          ..followRedirects = false
          ..headers['Accept'] = 'text/html';
        final response = await _client
            .send(request)
            .timeout(const Duration(seconds: 12));
        final location = response.headers['location'];
        if (response.statusCode >= 500) {
          throw const AuthException('学校统一认证服务暂时不可用，请稍后重试。');
        }
        if (location != null) {
          final redirect = Uri.parse(loginUri).resolve(location);
          if (redirect.scheme != 'https' ||
              redirect.host != Uri.parse(loginUri).host) {
            throw const AuthException('认证跳转地址不是已确认的 HTTPS 服务，尚未发送账号密码。');
          }
        }
      } on AuthException {
        rethrow;
      } on TimeoutException {
        throw const AuthException('连接统一认证服务超时，请稍后重试。');
      } catch (_) {
        throw const AuthException('连接学校统一认证服务失败，请稍后重试。');
      }
    }

    throw const AuthException(
      '当前 HAR 中的认证票据会由 HTTPS 跳转到 HTTP 教务系统。为保护账号，本版暂未提交密码；请学校提供 HTTPS 原生认证回调。',
    );
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
