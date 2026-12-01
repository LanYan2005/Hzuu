import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart';

import 'timetable_api.dart';
import 'timetable_data.dart';

/// CAS login and ticket exchange flow observed in the supplied HAR.
///
/// CAS serves the login form over HTTPS, but its service URL delegates to the
/// teaching system over HTTP. The redirect must be allowed to reach the
/// teaching host so that the server can exchange its one-time ticket for a new
/// teaching-system JSESSIONID. Cookies are stored in memory only.
class CampusAuthService {
  CampusAuthService({http.Client? client, Uri? apiBaseUri})
    : apiBaseUri = apiBaseUri ?? defaultTeachingBaseUri,
      _client = client ?? http.Client() {
    if (this.apiBaseUri.scheme != 'http' ||
        this.apiBaseUri.host != teachingHost ||
        this.apiBaseUri.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        this.apiBaseUri,
        'apiBaseUri',
        'Expected the captured HTTP teaching-system origin.',
      );
    }
  }

  static const loginUri = 'https://authserver.hzxy.edu.cn/authserver/login';
  static const teachingHost = 'jwglxt.hzxy.edu.cn';
  static final Uri defaultTeachingBaseUri = Uri(
    scheme: 'http',
    host: teachingHost,
  );

  final http.Client _client;
  final Uri apiBaseUri;
  bool _closed = false;
  String? _sessionCookie;
  String? _yearCode;
  String? _semesterCode;
  TimetableWeek? _initialWeek;

  String? get sessionCookie => _sessionCookie;
  TimetableWeek? get initialWeek => _initialWeek;
  String? get yearCode => _yearCode;
  String? get semesterCode => _semesterCode;
  bool get isAuthenticated => _sessionCookie != null;

  void close() {
    if (_closed) return;
    _closed = true;
    _sessionCookie = null;
    _client.close();
  }

  Future<void> signIn({
    required String account,
    required String password,
    String captcha = '',
  }) async {
    if (_closed) throw const AuthException('登录服务已关闭，请重启应用。');
    if (account.trim().isEmpty || password.isEmpty) {
      throw const AuthException('请输入校园账号和密码。');
    }
    clearSession();

    final jar = <String, String>{};
    try {
      // Seed the CAS form with the same nested service target observed in HAR.
      final service = Uri(
        scheme: 'http',
        host: teachingHost,
        path: '/sso/jziotlogin',
      ).toString();
      final initialUri = Uri.parse(
        loginUri,
      ).replace(queryParameters: {'service': service});
      var response = await _send(
        http.Request('GET', initialUri)..headers['Accept'] = 'text/html',
        jar,
      );
      var responseUri = initialUri;
      if (_isRedirect(response.statusCode)) {
        final next = _resolveLocation(responseUri, response);
        if (next.scheme != 'https' || next.host != Uri.parse(loginUri).host) {
          throw const AuthException('CAS 登录页跳转不符合 HAR 流程。');
        }
        responseUri = next;
        response = await _send(
          http.Request('GET', responseUri)..headers['Accept'] = 'text/html',
          jar,
        );
      }
      if (response.statusCode != 200) {
        throw AuthException('获取 CAS 登录页失败（${response.statusCode}）。');
      }

      final page = utf8.decode(response.bodyBytes, allowMalformed: true);
      final form = _parseLoginForm(page);
      final captchaRequired = await _requiresCaptcha(
        responseUri,
        account.trim(),
        jar,
      );
      if (captchaRequired && form.captchaSwitch == '2') {
        throw const AuthException('本次登录要求学校滑块验证码；当前版本未集成滑块交互，请先用学校官方页面完成验证。');
      }
      if (captchaRequired && captcha.trim().isEmpty) {
        throw const AuthException('本次登录要求验证码，请输入学校验证码后重试。');
      }

      final encryptedPassword = encryptPasswordForTesting(
        password,
        form.passwordSalt,
      );
      final postUri = responseUri.replace(path: '/authserver/login');
      final body = <String, String>{
        '_eventId': form.eventId,
        'cllt': form.loginType,
        'dllt': form.loginMode,
        'execution': form.execution,
        'lt': form.lt,
        'username': account.trim(),
        'password': encryptedPassword,
      };
      if (captchaRequired) body['captcha'] = captcha.trim();
      response = await _send(
        http.Request('POST', postUri)
          ..followRedirects = false
          ..headers.addAll({
            'Accept':
                'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'Content-Type': 'application/x-www-form-urlencoded',
            'Origin': responseUri.origin,
            'Referer': responseUri.toString(),
          })
          ..bodyFields = body,
        jar,
      );
      if (!_isRedirect(response.statusCode)) {
        throw AuthException(
          'CAS 拒绝了登录请求（HTTP ${response.statusCode}）；可能是账号密码不匹配或验证码未通过。',
        );
      }

      var next = _resolveLocation(postUri, response);
      final casHost = Uri.parse(loginUri).host;
      if (next.scheme == 'https' && next.host == casHost) {
        // HAR flow: CAS returns a ticket-bearing login URL, which must be
        // fetched once to exchange the ticket for the teaching-system SSO URL.
        responseUri = next;
        response = await _send(
          http.Request('GET', responseUri)..headers['Accept'] = 'text/html',
          jar,
        );
        if (!_isRedirect(response.statusCode)) {
          throw AuthException('CAS 票据校验未返回跳转（HTTP ${response.statusCode}）。');
        }
        next = _resolveLocation(responseUri, response);
      }
      if (next.scheme != 'http' || next.host != teachingHost) {
        final queryKeys = next.queryParametersAll.keys.toList()..sort();
        throw AuthException(
          'CAS 票据跳转目标不匹配（${next.scheme}://${next.host}${next.path}；'
          'query keys: ${queryKeys.join(',')}）。',
        );
      }

      // Follow the HTTP SSO bridge, including the ;jsessionid redirect and
      // ticketlogin exchange. Never forward CAS cookies to the teaching host.
      final schoolJar = <String, String>{};
      responseUri = next;
      for (var hop = 0; hop < 8; hop++) {
        response = await _send(
          http.Request('GET', responseUri)..headers['Accept'] = 'text/html',
          schoolJar,
        );
        if (!_isRedirect(response.statusCode)) break;
        final location = response.headers['location'];
        if (location == null || location.isEmpty) break;
        next = _resolveLocation(responseUri, response);
        if (next.host != teachingHost || next.scheme != 'http') {
          throw const AuthException('教务系统重定向离开 HAR 中的 HTTP 服务。');
        }
        responseUri = next;
      }

      final cookie = _cookieHeader(schoolJar);
      if (!schoolJar.containsKey('JSESSIONID') ||
          !responseUri.path.contains('/jwglxt/xtgl/index_initMenu.html')) {
        throw const AuthException('CAS 登录已返回，但教务系统未建立有效 JSESSIONID。');
      }
      final timetableResponse = await _clientRequest(
        http.Request(
            'POST',
            apiBaseUri.replace(
              path: '/jwglxt/kbcx/xskbcx_cxXsgrkb.html',
              queryParameters: const {'gnmkdm': 'N253508'},
            ),
          )
          ..followRedirects = false
          ..headers.addAll({
            'Accept': 'application/json, text/javascript, */*; q=0.01',
            'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
            'X-Requested-With': 'XMLHttpRequest',
            'Cookie': cookie,
            'Referer': apiBaseUri
                .replace(
                  path: '/jwglxt/kbcx/xskbcx_cxXsgrkb.html',
                  queryParameters: const {'gnmkdm': 'N253508'},
                )
                .toString(),
          })
          ..bodyFields = const {
            'kclbdm': '',
            'kclxdm': '',
            'kzlx': 'ck',
            'xnm': '2026',
            'xqm': '3',
            'xsdm': '',
          },
      );
      response = timetableResponse;
      if (response.statusCode != 200 || !_looksLikeJson(response)) {
        throw const AuthException('教务会话已建立，但课表接口未返回 JSON，请重新登录。');
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map || decoded['kbList'] is! List) {
        throw const AuthException('课表响应缺少 kbList，暂不能确认真实课表会话。');
      }

      _initialWeek = const HzuTimetableParser().parse(
        Map<String, dynamic>.from(decoded),
        monday: DateTime(2026, 9, 7),
      );
      _sessionCookie = cookie;
      // These match the current-term fields observed in the HAR.
      _yearCode = '2026';
      _semesterCode = '3';
    } on AuthException {
      rethrow;
    } on TimeoutException {
      clearSession();
      throw const AuthException('校园登录请求超时，请检查网络后重试。');
    } on FormatException {
      clearSession();
      throw const AuthException('学校认证响应格式异常。');
    } catch (_) {
      clearSession();
      throw const AuthException('校园登录流程失败，请检查网络或验证码后重试。');
    }
  }

  Future<http.Response> _send(
    http.Request request,
    Map<String, String> jar,
  ) async {
    // Follow every redirect ourselves so cookies from intermediate CAS/SSO
    // responses are captured before the next request is issued.
    request.followRedirects = false;
    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 18));
    _absorbCookies(response, jar);
    return http.Response.fromStream(response);
  }

  Future<http.Response> _clientRequest(http.Request request) async {
    return http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 18)),
    );
  }

  static void _absorbCookies(
    http.StreamedResponse response,
    Map<String, String> jar,
  ) {
    for (final raw
        in response.headers['set-cookie']?.split(RegExp(r',(?=\s*[^;,=]+=)')) ??
            const <String>[]) {
      final pair = raw.split(';').first.trim();
      final separator = pair.indexOf('=');
      if (separator <= 0) continue;
      final name = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1).trim();
      if (value.isEmpty) {
        jar.remove(name);
      } else {
        jar[name] = value;
      }
    }
  }

  static String _cookieHeader(Map<String, String> jar) =>
      jar.entries.map((entry) => '${entry.key}=${entry.value}').join('; ');

  static bool _isRedirect(int status) => status >= 300 && status < 400;

  static Uri _resolveLocation(Uri current, http.Response response) {
    final location = response.headers['location'];
    if (location == null || location.isEmpty) {
      throw const AuthException('登录响应缺少 Location 重定向地址。');
    }
    return current.resolve(location);
  }

  static bool _looksLikeJson(http.Response response) {
    final type = response.headers['content-type'] ?? '';
    if (type.toLowerCase().contains('json')) return true;
    final prefix = utf8
        .decode(response.bodyBytes.take(64).toList(), allowMalformed: true)
        .trimLeft();
    return prefix.startsWith('{') || prefix.startsWith('[');
  }

  static _CasForm _parseLoginForm(String html) {
    String? input(String name) {
      final escaped = RegExp.escape(name);
      final tag = RegExp(
        '<input\\b(?=[^>]*(?:name|id)=(["\\x27])$escaped\\1)[^>]*>',
        caseSensitive: false,
      ).firstMatch(html)?.group(0);
      if (tag == null) return null;
      final value = RegExp(
        r"""\bvalue\s*=\s*(['"])(.*?)\1""",
        caseSensitive: false,
      ).firstMatch(tag)?.group(2);
      return value == null ? '' : _decodeHtml(value);
    }

    final execution = input('execution');
    if (execution == null || execution.isEmpty) {
      throw const AuthException('CAS 登录页缺少 execution 动态参数。');
    }
    final salt = input('pwdEncryptSalt') ?? input('encryptSalt') ?? '';
    final loginType = 'userNameLogin';
    final loginMode = _formValue(html, 'dllt', prefer: 'generalLogin');
    final eventId = _formValue(html, '_eventId', prefer: 'submit');
    final lt = _formValue(html, 'lt', prefer: '');
    final switchMatch = RegExp(
      r'captchaSwitch\s*=\s*["\x27]?(\d+)',
      caseSensitive: false,
    ).firstMatch(html);
    return _CasForm(
      execution: execution,
      eventId: eventId,
      loginType: loginType,
      loginMode: loginMode,
      lt: lt,
      passwordSalt: salt,
      captchaRequired: false,
      captchaSwitch: switchMatch?.group(1) ?? '1',
    );
  }

  static String _formValue(String html, String name, {required String prefer}) {
    final tags = RegExp(
      '<input\\b[^>]*>',
      caseSensitive: false,
    ).allMatches(html).map((match) => match.group(0)!).toList();
    for (final tag in tags) {
      final attr = RegExp(
        r"""(?:name|id)\s*=\s*(['"])(.*?)\1""",
        caseSensitive: false,
      ).allMatches(tag);
      if (!attr.any(
        (match) => match.group(2)!.toLowerCase() == name.toLowerCase(),
      )) {
        continue;
      }
      final value = RegExp(
        r"""\bvalue\s*=\s*(['"])(.*?)\1""",
        caseSensitive: false,
      ).firstMatch(tag)?.group(2);
      if (value != null && value.isNotEmpty) return _decodeHtml(value);
    }
    return prefer;
  }

  Future<bool> _requiresCaptcha(
    Uri loginPage,
    String account,
    Map<String, String> jar,
  ) async {
    final uri = loginPage
        .resolve('/authserver/checkNeedCaptcha.htl')
        .replace(
          queryParameters: {
            'username': account,
            '_': DateTime.now().millisecondsSinceEpoch.toString(),
          },
        );
    final response = await _send(
      http.Request('GET', uri)
        ..headers.addAll({
          'Accept': 'application/json, text/javascript, */*; q=0.01',
          'X-Requested-With': 'XMLHttpRequest',
          'Referer': loginPage.toString(),
        }),
      jar,
    );
    if (response.statusCode != 200) {
      throw const AuthException('检查验证码状态失败，请稍后重试。');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map) {
      throw const AuthException('学校验证码状态响应格式异常。');
    }
    return decoded['isNeed'] == true;
  }

  static String _decodeHtml(String value) => value
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  @visibleForTesting
  static String encryptPasswordForTesting(String password, String salt) =>
      _encryptPassword(password, salt);

  static String _encryptPassword(String password, String salt) {
    if (salt.isEmpty) return password;
    final key = utf8.encode(salt.trim());
    if (key.length != 16) {
      throw const AuthException('CAS 密码加密参数格式已变化，请更新登录适配。');
    }
    const chars = 'ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678';
    final random = math.Random.secure();
    final ivBuffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      ivBuffer.writeCharCode(chars.codeUnitAt(random.nextInt(chars.length)));
    }
    final prefixBuffer = StringBuffer();
    for (var i = 0; i < 64; i++) {
      prefixBuffer.writeCharCode(
        chars.codeUnitAt(random.nextInt(chars.length)),
      );
    }
    final iv = utf8.encode(ivBuffer.toString());
    final plain = utf8.encode('${prefixBuffer.toString()}$password');
    final cipher =
        PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(AESEngine()))
          ..init(
            true,
            PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
              ParametersWithIV<KeyParameter>(KeyParameter(key), iv),
              null,
            ),
          );
    return base64Encode(cipher.process(plain));
  }

  void clearSession() {
    _sessionCookie = null;
    _yearCode = null;
    _semesterCode = null;
    _initialWeek = null;
  }
}

class _CasForm {
  const _CasForm({
    required this.execution,
    required this.eventId,
    required this.loginType,
    required this.loginMode,
    required this.lt,
    required this.passwordSalt,
    required this.captchaRequired,
    required this.captchaSwitch,
  });

  final String execution;
  final String eventId;
  final String loginType;
  final String loginMode;
  final String lt;
  final String passwordSalt;
  final bool captchaRequired;
  final String captchaSwitch;
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
