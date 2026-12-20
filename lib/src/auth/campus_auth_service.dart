import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../api/timetable_parser.dart';
import '../crypto/cas_password_encryptor.dart';
import '../model/timetable_data.dart';
import '../net/cookie_jar.dart';
import '../net/http_clients.dart';
import '../net/semi_path_http.dart';
import 'auth_exception.dart';

/// CAS 登录与教务票据交换，行为对齐原生 [CampusAuthService]。
class CampusAuthService {
  CampusAuthService({http.Client? client, Uri? apiBaseUri})
      : apiBaseUri = apiBaseUri ?? defaultTeachingBaseUri,
        _client = client ?? createIpv4HttpClient() {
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

  final Uri apiBaseUri;
  http.Client _client;
  bool _closed = false;
  String? _sessionCookie;
  String? _yearCode;
  String? _semesterCode;
  TimetableWeek? _initialWeek;

  String? get sessionCookie => _sessionCookie;
  String? get yearCode => _yearCode;
  String? get semesterCode => _semesterCode;
  TimetableWeek? get initialWeek => _initialWeek;
  bool get isAuthenticated => _sessionCookie != null;

  void close() {
    if (_closed) return;
    _closed = true;
    _sessionCookie = null;
    _client.close();
  }

  void clearSession() {
    _sessionCookie = null;
    _yearCode = null;
    _semesterCode = null;
    _initialWeek = null;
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
      final innerService = 'http://$teachingHost/sso/jziotlogin';
      final nestedService =
          '$loginUri?service=${Uri.encodeQueryComponent(innerService)}';
      final skipLoginUri = Uri.parse(
        '$loginUri?skip=skip&service=${Uri.encodeQueryComponent(nestedService)}',
      );
      jar.putIfAbsent(
        'org.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE',
        () => 'zh_CN',
      );

      var responseUri = Uri.parse(
        '$loginUri?service=${Uri.encodeQueryComponent(innerService)}&sessionid=',
      );
      var response = await _send(
        http.Request('GET', responseUri)..headers.addAll(_casBrowserHeaders),
        jar,
      );
      debugPrint('CAS seed GET $responseUri -> ${response.statusCode}');
      final casHost = Uri.parse(loginUri).host;

      for (var hop = 0; hop < 6; hop++) {
        if (!_isRedirect(response.statusCode)) break;
        final next = _resolveLocation(responseUri, response);
        debugPrint(
          'CAS seed hop $hop -> ${next.scheme}://${next.host}${next.path}',
        );
        if (next.host != casHost) {
          responseUri = skipLoginUri;
          response = await _send(
            http.Request('GET', responseUri)..headers.addAll(_casBrowserHeaders),
            jar,
          );
          debugPrint('CAS skip GET $responseUri -> ${response.statusCode}');
          break;
        }
        responseUri = next;
        response = await _send(
          http.Request('GET', responseUri)..headers.addAll(_casBrowserHeaders),
          jar,
        );
      }

      if (response.statusCode != 200) {
        responseUri = skipLoginUri;
        response = await _send(
          http.Request('GET', responseUri)..headers.addAll(_casBrowserHeaders),
          jar,
        );
        debugPrint('CAS skip fallback GET -> ${response.statusCode}');
      }
      if (response.statusCode != 200) {
        final cleaned = response.body.replaceAll(RegExp(r'\s+'), ' ').trim();
        final snippet = cleaned.length <= 180
            ? cleaned
            : cleaned.substring(0, 180);
        throw AuthException('获取 CAS 登录页失败（${response.statusCode}）：$snippet');
      }

      final form = _parseLoginForm(response.body);
      debugPrint(
        'CAS form ok switch=${form.captchaSwitch} jar=${jar.keys.join(',')}',
      );
      final captchaRequired =
          await _requiresCaptcha(responseUri, account.trim(), jar);
      if (captchaRequired) {
        debugPrint(
          'checkNeedCaptcha isNeed=true switch=${form.captchaSwitch}; '
          'continue with empty captcha per HAR',
        );
      }

      final encryptedPassword =
          CasPasswordEncryptor.encrypt(password, form.passwordSalt);
      final postUri = Uri.parse(
        '$loginUri?service=${Uri.encodeQueryComponent(nestedService)}',
      );
      final postBody = {
        '_eventId': form.eventId,
        'cllt': form.loginType,
        'dllt': form.loginMode,
        'execution': form.execution,
        'lt': form.lt,
        'username': account.trim(),
        'password': encryptedPassword,
        'captcha': captcha.trim(),
      };
      response = await _send(
        http.Request('POST', postUri)
          ..headers.addAll({
            'Accept':
                'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'Content-Type': 'application/x-www-form-urlencoded',
            'Origin': '${responseUri.scheme}://${responseUri.host}',
            'Referer': responseUri.toString(),
          })
          ..bodyFields = postBody,
        jar,
      );
      debugPrint('CAS POST -> ${response.statusCode}');
      if (!_isRedirect(response.statusCode)) {
        throw AuthException(
          'CAS 拒绝了登录请求（HTTP ${response.statusCode}）；'
          '可能是账号密码不匹配，或本次登录需要验证码。',
        );
      }

      var next = _resolveLocation(postUri, response);
      if (next.scheme == 'https' && next.host == casHost) {
        responseUri = next;
        response = await _send(
          http.Request('GET', responseUri)..headers['Accept'] = 'text/html',
          jar,
        );
        if (!_isRedirect(response.statusCode)) {
          throw AuthException(
            'CAS 票据校验未返回跳转（HTTP ${response.statusCode}）。',
          );
        }
        next = _resolveLocation(responseUri, response);
      }
      if (next.scheme != 'http' || next.host != teachingHost) {
        throw AuthException(
          'CAS 票据跳转目标不匹配（${next.scheme}://${next.host}${next.path}；'
          'query keys: ${_queryKeysSafe(next)}）。',
        );
      }

      // SSO bridge：CAS cookie 与教务 cookie 分开。
      _client = createPlainHttpClient();
      final schoolJar = <String, String>{};
      responseUri = _captureJsessionId(next, schoolJar);
      final ssoClient = createPlainHttpClient();
      try {
        for (var hop = 0; hop < 8; hop++) {
          responseUri = _captureJsessionId(responseUri, schoolJar);
          final hopJar = teachingBridgeJar(schoolJar);
          final referer = hop == 0
              ? 'https://authserver.hzxy.edu.cn/authserver/login'
              : 'http://jwglxt.hzxy.edu.cn/sso/jziotlogin';
          response = await _teachingGet(
            responseUri,
            hopJar,
            referer: referer,
            client: ssoClient,
          );
          absorbResponseCookies(response, schoolJar);
          if (!_isRedirect(response.statusCode)) {
            debugPrint('SSO hop $hop final status=${response.statusCode}');
            break;
          }
          final location = response.headers['location'];
          if (location == null || location.isEmpty) break;
          try {
            next = _captureJsessionId(
              responseUri.resolve(location.trim()),
              schoolJar,
            );
          } catch (_) {
            throw AuthException('教务重定向地址无法解析（hop $hop）。');
          }
          if (next.host == 'authserver.hzxy.edu.cn') {
            throw const AuthException('教务 SSO 未建立会话，又跳回了统一认证（请重试）。');
          }
          if (next.host != teachingHost || next.scheme != 'http') {
            throw AuthException(
              '教务系统重定向离开 HTTP 教务主机（${next.scheme}://${next.host}${next.path}）。',
            );
          }
          responseUri = next;
        }
      } finally {
        ssoClient.close();
      }

      final cookie = cookieHeader(schoolJar);
      if (!schoolJar.containsKey('JSESSIONID') ||
          !responseUri.path.contains('/jwglxt/xtgl/index_initMenu.html')) {
        debugPrint(
          'SSO incomplete path=${responseUri.path} '
          'hasJ=${schoolJar.containsKey('JSESSIONID')} '
          'keys=${schoolJar.keys.join(',')}',
        );
        throw const AuthException('CAS 登录已返回，但教务系统未建立有效 JSESSIONID。');
      }

      final timetableUri = apiBaseUri.replace(
        path: '/jwglxt/kbcx/xskbcx_cxXsgrkb.html',
        queryParameters: const {'gnmkdm': 'N253508'},
      );
      final timetableReq = http.Request('POST', timetableUri)
        ..followRedirects = false
        ..headers.addAll({
          'Accept': 'application/json, text/javascript, */*; q=0.01',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          'X-Requested-With': 'XMLHttpRequest',
          'Cookie': cookie,
          'Referer':
              '$apiBaseUri/jwglxt/kbcx/xskbcx_cxXsgrkb.html?gnmkdm=N253508',
          'User-Agent': browserUserAgent,
        })
        ..bodyFields = {
          'kclbdm': '',
          'kclxdm': '',
          'kzlx': 'ck',
          'xnm': '2026',
          'xqm': '3',
          'xsdm': '',
        };
      final streamed =
          await _client.send(timetableReq).timeout(const Duration(seconds: 18));
      response = await http.Response.fromStream(streamed);
      final bodyBytes = response.bodyBytes;
      if (response.statusCode != 200 || !_looksLikeJson(response, bodyBytes)) {
        throw const AuthException('教务会话已建立，但课表接口未返回 JSON，请重新登录。');
      }
      late final Map<String, dynamic> decoded;
      try {
        final raw = jsonDecode(utf8.decode(bodyBytes));
        if (raw is! Map) {
          throw const FormatException('not map');
        }
        decoded = Map<String, dynamic>.from(raw);
      } catch (_) {
        throw const AuthException('课表响应缺少 kbList，暂不能确认真实课表会话。');
      }
      if (decoded['kbList'] is! List) {
        throw const AuthException('课表响应缺少 kbList，暂不能确认真实课表会话。');
      }

      final semesterMonday = DateTime(2026, 9, 7);
      final today = DateTime.now();
      final currentWeek = (((DateTime(today.year, today.month, today.day)
                      .difference(semesterMonday)
                      .inDays) ~/
                  7) +
              1)
          .clamp(1, 18);
      _initialWeek = const HzuTimetableParser().parse(
        decoded,
        monday: shiftDate(semesterMonday, (currentWeek - 1) * 7),
        week: currentWeek,
      );
      _sessionCookie = cookie;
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
    } catch (e, st) {
      clearSession();
      debugPrint('login failed: $e\n$st');
      throw const AuthException('校园登录流程失败，请检查网络或验证码后重试。');
    }
  }

  Future<http.Response> _teachingGet(
    Uri uri,
    Map<String, String> jar, {
    required String referer,
    required http.Client client,
  }) async {
    final headers = <String, String>{
      ...browserHeaders,
      'Connection': 'close',
      'Referer': referer,
      if (jar.isNotEmpty) 'Cookie': cookieHeader(jar),
    };
    final url = uri.toString();
    if (hasSemiJsessionId(uri.path) || hasSemiJsessionId(url)) {
      return SemiPathHttp.get(url, headers: headers);
    }
    final req = http.Request('GET', uri)
      ..followRedirects = false
      ..headers.addAll(headers);
    final streamed =
        await client.send(req).timeout(const Duration(seconds: 10));
    return http.Response.fromStream(streamed);
  }

  Future<http.Response> _send(
    http.Request request,
    Map<String, String> jar,
  ) async {
    request.followRedirects = false;
    request.headers.putIfAbsent('Connection', () => 'close');
    for (final entry in _casBrowserHeaders.entries) {
      request.headers.putIfAbsent(entry.key, () => entry.value);
    }
    if (jar.isNotEmpty) request.headers['Cookie'] = cookieHeader(jar);
    debugPrint('HTTP ${request.method} ${request.url}');
    final streamed =
        await _client.send(request).timeout(const Duration(seconds: 18));
    debugPrint('HTTP ${request.method} ${request.url} -> ${streamed.statusCode}');
    final response = await http.Response.fromStream(streamed);
    absorbResponseCookies(response, jar);
    return response;
  }

  Future<bool> _requiresCaptcha(
    Uri loginPage,
    String account,
    Map<String, String> jar,
  ) async {
    debugPrint('captcha check jar keys=${jar.keys.join(',')}');
    final checkUrl =
        '${loginPage.resolve('/authserver/checkNeedCaptcha.htl').toString().split('?').first}'
        '?username=${Uri.encodeQueryComponent(account)}'
        '&_=${DateTime.now().millisecondsSinceEpoch}';
    final response = await _send(
      http.Request('GET', Uri.parse(checkUrl))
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
    late final Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(response.body);
      if (raw is! Map) throw const FormatException('not map');
      decoded = Map<String, dynamic>.from(raw);
    } catch (_) {
      throw const AuthException('学校验证码状态响应格式异常。');
    }
    final value = decoded['isNeed'];
    final need = switch (value) {
      null => false,
      bool b => b,
      num n => n.toInt() != 0,
      _ => value.toString().toLowerCase() == 'true',
    };
    debugPrint('checkNeedCaptcha isNeed=$need');
    return need;
  }

  static const _casBrowserHeaders = {
    'User-Agent': browserUserAgent,
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8',
    'Accept-Language': 'zh-CN,zh;q=0.9',
  };

  static bool _isRedirect(int status) => status >= 300 && status < 400;

  static Uri _resolveLocation(Uri current, http.Response response) {
    final location = response.headers['location'];
    if (location == null || location.isEmpty) {
      throw const AuthException('登录响应缺少 Location 重定向地址。');
    }
    return current.resolve(location.trim());
  }

  /// 抽出 JSESSIONID 写入 jar，但**保留** path 中的 `;jsessionid=`。
  static Uri _captureJsessionId(Uri uri, Map<String, String> jar) {
    final re = RegExp(r';jsessionid=([^;/?#]*)', caseSensitive: false);
    final match = re.firstMatch(uri.toString()) ?? re.firstMatch(uri.path);
    if (match != null) {
      final token = match.group(1) ?? '';
      if (token.isNotEmpty) jar['JSESSIONID'] = token;
    }
    return uri;
  }

  static String _queryKeysSafe(Uri uri) {
    final raw = uri.query;
    if (raw.isEmpty) return '';
    final keys = raw
        .split('&')
        .where((e) => e.isNotEmpty)
        .map((e) => e.split('=').first)
        .toList()
      ..sort();
    return keys.join(',');
  }

  static bool _looksLikeJson(http.Response response, List<int> body) {
    final type = response.headers['content-type'] ?? '';
    if (type.toLowerCase().contains('json')) return true;
    final prefix =
        utf8.decode(body.take(64).toList(), allowMalformed: true).trimLeft();
    return prefix.startsWith('{') || prefix.startsWith('[');
  }

  static String _decodeHtml(String value) => value
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  static _CasForm _parseLoginForm(String html) {
    String? input(String name) {
      final escaped = RegExp.escape(name);
      final tag = RegExp(
        '<input\\b(?=[^>]*(?:name|id)=(["\\x27])$escaped\\1)[^>]*>',
        caseSensitive: false,
      ).firstMatch(html)?.group(0);
      if (tag == null) return null;
      final value = RegExp(
        r'''\bvalue\s*=\s*(['"])(.*?)\1''',
        caseSensitive: false,
      ).firstMatch(tag)?.group(2);
      return value == null ? '' : _decodeHtml(value);
    }

    final execution = input('execution');
    if (execution == null || execution.isEmpty) {
      throw const AuthException('CAS 登录页缺少 execution 动态参数。');
    }
    final salt = input('pwdEncryptSalt') ?? input('encryptSalt') ?? '';
    final switchMatch = RegExp(
      r'''captchaSwitch\s*=\s*["']?(\d+)''',
      caseSensitive: false,
    ).firstMatch(html);
    return _CasForm(
      execution: execution,
      eventId: _formValue(html, '_eventId', prefer: 'submit'),
      loginType: 'userNameLogin',
      loginMode: _formValue(html, 'dllt', prefer: 'generalLogin'),
      lt: _formValue(html, 'lt', prefer: ''),
      passwordSalt: salt,
      captchaSwitch: switchMatch?.group(1) ?? '1',
    );
  }

  static String _formValue(String html, String name, {required String prefer}) {
    final tags = RegExp(r'<input\b[^>]*>', caseSensitive: false).allMatches(html);
    for (final match in tags) {
      final tag = match.group(0)!;
      final attrs = RegExp(
        r'''(?:name|id)\s*=\s*(['"])(.*?)\1''',
        caseSensitive: false,
      ).allMatches(tag);
      final hasName = attrs.any(
        (a) => (a.group(2) ?? '').toLowerCase() == name.toLowerCase(),
      );
      if (!hasName) continue;
      final value = RegExp(
        r'''\bvalue\s*=\s*(['"])(.*?)\1''',
        caseSensitive: false,
      ).firstMatch(tag)?.group(2);
      if (value != null && value.isNotEmpty) return _decodeHtml(value);
    }
    return prefer;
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
    required this.captchaSwitch,
  });

  final String execution;
  final String eventId;
  final String loginType;
  final String loginMode;
  final String lt;
  final String passwordSalt;
  final String captchaSwitch;
}
