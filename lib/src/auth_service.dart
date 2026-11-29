import 'dart:async';

import 'package:http/http.dart' as http;

/// Checks the school's HTTPS CAS endpoint without submitting credentials.
///
/// The supplied HAR shows the CAS ticket redirecting to the teaching system
/// over HTTP. Until the school provides an HTTPS native SSO handoff, this
/// service only checks connectivity and never posts the account or password.
class CampusAuthService {
  CampusAuthService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  void close() => _client.close();
  static const loginUri = 'https://authserver.hzxy.edu.cn/authserver/login';

  Future<void> signIn({
    required String account,
    required String password,
  }) async {
    if (account.trim().isEmpty || password.isEmpty) {
      throw const AuthException('请输入校园账号和密码。');
    }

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
          throw const AuthException('学校认证服务返回了 HTTP 跳转；账号密码尚未发送。');
        }
      }
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException('连接统一认证服务超时，请稍后重试。');
    } catch (_) {
      throw const AuthException('连接学校统一认证服务失败，请稍后重试。');
    }

    throw const AuthException(
      '已连接学校认证服务，但当前接口尚未实现真实登录：抓包显示票据会跳转到 HTTP 教务系统，账号密码没有提交。',
    );
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
