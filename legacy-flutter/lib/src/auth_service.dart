import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart';

import 'ipv4_http_client.dart';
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
  static const _browserHeaders = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
  };

  static const teachingHost = 'jwglxt.hzxy.edu.cn';
  static final Uri defaultTeachingBaseUri = Uri(
    scheme: 'http',
    host: teachingHost,
  );

  http.Client _client;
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
        http.Request('GET', initialUri)..headers.addAll(_browserHeaders),
        jar,
      );
      debugPrint('CAS GET $initialUri -> ${response.statusCode}');
      var responseUri = initialUri;
      if (_isRedirect(response.statusCode)) {
        final next = _resolveLocation(responseUri, response);
        if (next.scheme != 'https' || next.host != Uri.parse(loginUri).host) {
          throw const AuthException('CAS 登录页跳转不符合 HAR 流程。');
        }
        responseUri = next;
        response = await _send(
          http.Request('GET', responseUri)..headers.addAll(_browserHeaders),
          jar,
        );
        debugPrint('CAS redirect GET $responseUri -> ${response.statusCode}');
      }
      if (response.statusCode != 200) {
        final snippet = utf8
            .decode(response.bodyBytes, allowMalformed: true)
            .replaceAll(RegExp(r'\s+'), ' ');
        final cut = snippet.length < 180 ? snippet : snippet.substring(0, 180);
        debugPrint('CAS login page failed: ${response.statusCode} uri=$responseUri body=$cut');
        throw AuthException('获取 CAS 登录页失败（${response.statusCode}）：$cut');
      }

      final page = utf8.decode(response.bodyBytes, allowMalformed: true);
      final form = _parseLoginForm(page);
      debugPrint('CAS form parsed');
      debugPrint('CAS checking captcha…');
      final captchaRequired = await _requiresCaptcha(
        responseUri,
        account.trim(),
        jar,
      );
      debugPrint('CAS captcha done: $captchaRequired');
      if (captchaRequired && form.captchaSwitch == '2') {
        throw const AuthException('本次登录要求学校滑块验证码；当前版本未集成滑块交互，请先用学校官方页面完成验证。');
      }
      if (captchaRequired && captcha.trim().isEmpty) {
        throw const AuthException('本次登录要求验证码，请输入学校验证码后重试。');
      }

      debugPrint('CAS captchaRequired=$captchaRequired');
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
      debugPrint('CAS posting login…');
      debugPrint('CAS POST start');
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
      debugPrint('CAS POST -> ${response.statusCode}');
      if (!_isRedirect(response.statusCode)) {
        throw AuthException(
          'CAS 拒绝了登录请求（HTTP ${response.statusCode}）；可能是账号密码不匹配或验证码未通过。',
        );
      }

      var next = _resolveLocation(postUri, response);
      debugPrint('CAS POST location -> $next');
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
        throw AuthException(
          'CAS 票据跳转目标不匹配（${next.scheme}://${next.host}${next.path}；'
          'query keys: ${_queryKeysSafe(next)}）。',
        );
      }

      // Follow the HTTP SSO bridge exactly like the HAR browser:
      // keep ;jsessionid= in the path AND send JSESSIONID+route cookies.
      // Stripping path / dropping route makes the LB hit another node and
      // bounce back to CAS. Dart HttpClient may hang on ;jsessionid= — fall
      // back to device curl for those hops.
      final oldClient = _client;
      _client = createPlainHttpClient();
      oldClient.close();
      final schoolJar = <String, String>{};
      responseUri = _captureJsessionId(next, schoolJar);
      final ssoClient = createPlainHttpClient();
      try {
        for (var hop = 0; hop < 8; hop++) {
          responseUri = _captureJsessionId(responseUri, schoolJar);
          final semiToken = RegExp(
            r';jsessionid=([^;/?#]*)',
            caseSensitive: false,
          ).firstMatch(responseUri.toString())?.group(1);
          debugPrint(
            'SSO hop $hop semiToken=${semiToken == null ? 'none' : 'present'} '
            'sameAsCookie=${semiToken != null && semiToken == schoolJar['JSESSIONID']}',
          );
          // route 是教务负载均衡粘滞 Cookie。带上它才能保证后续跳转命中
          // 保存了 ticket 会话的同一台 Tomcat；丢掉它会跳回统一认证。
          final hopJar = <String, String>{
            if (schoolJar['JSESSIONID'] != null)
              'JSESSIONID': schoolJar['JSESSIONID']!,
            if (schoolJar['route'] != null) 'route': schoolJar['route']!,
          };
          debugPrint('SSO hop $hop cookies=${hopJar.keys.join(',')}');
          debugPrint(
            'SSO hop $hop -> ${_redactPath(responseUri.path)} '
            'qKeys=${_queryKeysSafe(responseUri)} '
            'semi=${responseUri.path.toLowerCase().contains(';jsessionid=')} '
            'jarKeys=${hopJar.keys.join(',')} '
            'heldRoute=${schoolJar.containsKey('route')}',
          );
          final referer = hop == 0
              ? 'https://authserver.hzxy.edu.cn/authserver/login'
              : 'http://jwglxt.hzxy.edu.cn/sso/jziotlogin';
          final sw = Stopwatch()..start();
          debugPrint('HTTP GET ${_redactUri(responseUri)}');
          response = await _teachingGet(
            responseUri,
            hopJar,
            referer: referer,
            client: ssoClient,
          );
          debugPrint(
            'HTTP GET ${_redactUri(responseUri)} -> ${response.statusCode} '
            'in ${sw.elapsedMilliseconds}ms',
          );
          _absorbCookies(response, schoolJar);
          if (!_isRedirect(response.statusCode)) {
            debugPrint('SSO hop $hop final status=${response.statusCode}');
            break;
          }
          final location = response.headers['location'];
          if (location == null || location.isEmpty) {
            debugPrint(
              'SSO hop $hop missing Location, headers=${response.headers.keys.toList()}',
            );
            break;
          }
          try {
            next = _captureJsessionId(
              responseUri.resolve(location.trim()),
              schoolJar,
            );
          } catch (error) {
            debugPrint('SSO hop $hop resolve failed: $error');
            throw AuthException('教务重定向地址无法解析（hop $hop）。');
          }
          debugPrint(
            'SSO hop $hop next -> ${next.scheme}://${next.host}${_redactPath(next.path)} '
            'qKeys=${_queryKeysSafe(next)}',
          );
          if (next.host == 'authserver.hzxy.edu.cn') {
            throw const AuthException(
              '教务 SSO 未建立会话，又跳回了统一认证（请重试）。',
            );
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

      final cookie = _cookieHeader(schoolJar);
      if (!schoolJar.containsKey('JSESSIONID') ||
          !responseUri.path.contains('/jwglxt/xtgl/index_initMenu.html')) {
        debugPrint(
          'SSO incomplete path=${responseUri.path} '
          'hasJ=${schoolJar.containsKey('JSESSIONID')} keys=${schoolJar.keys.join(',')}',
        );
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
    } on AuthException catch (error) {
      // ignore: avoid_print
      print('login AuthException: ${error.message}');
      rethrow;
    } on TimeoutException catch (error) {
      clearSession();
      // ignore: avoid_print
      print('login TimeoutException: $error');
      throw const AuthException('校园登录请求超时，请检查网络后重试。');
    } on FormatException catch (error) {
      clearSession();
      // ignore: avoid_print
      print('login FormatException: $error');
      throw const AuthException('学校认证响应格式异常。');
    } catch (error, stack) {
      clearSession();
      // ignore: avoid_print
      print('login failed: $error\n$stack');
      throw const AuthException('校园登录流程失败，请检查网络或验证码后重试。');
    }
  }

  /// 不触发 queryParameters 解析，避免坏 verify 串抛 FormatException。
  static String _queryKeysSafe(Uri uri) {
    final raw = uri.query;
    if (raw.isEmpty) return '';
    final keys = <String>[];
    for (final part in raw.split('&')) {
      if (part.isEmpty) continue;
      keys.add(part.split('=').first);
    }
    keys.sort();
    return keys.join(',');
  }


  /// 从 Tomcat URL 抽出 JSESSIONID 写入 Cookie jar，但**保留** path 中的
  /// `;jsessionid=`（与 HAR 浏览器一致；剥掉会导致 LB 丢会话跳回 CAS）。
  static Uri _captureJsessionId(Uri uri, Map<String, String> jar) {
    final re = RegExp(r';jsessionid=([^;/?#]*)', caseSensitive: false);
    final match = re.firstMatch(uri.toString()) ?? re.firstMatch(uri.path);
    if (match != null) {
      final token = match.group(1) ?? '';
      if (token.isNotEmpty) jar['JSESSIONID'] = token;
    }
    return uri;
  }

  static String _redactPath(String path) {
    return path.replaceAll(
      RegExp(r';jsessionid=[^;/?#]*', caseSensitive: false),
      ';jsessionid=<redacted>',
    );
  }

  static String _redactUri(Uri uri) =>
      '${uri.scheme}://${uri.host}${_redactPath(uri.path)}'
      '${uri.query.isEmpty ? '' : '?${_queryKeysSafe(uri)}'}';

  static const _campusHttp = MethodChannel('hzuu/campus_http');

  /// 教务 GET：普通 path 走 HttpClient；`;jsessionid=` 走 Android 原生
  /// HttpURLConnection（App 内 curl 被 SELinux 拦截；Dart 栈会挂起）。
  Future<http.Response> _teachingGet(
    Uri uri,
    Map<String, String> jar, {
    required String referer,
    required http.Client client,
  }) async {
    final headers = <String, String>{
      ..._browserHeaders,
      'Connection': 'close',
      'Referer': referer,
      if (jar.isNotEmpty) 'Cookie': _cookieHeader(jar),
    };
    final hasSemi = uri.path.toLowerCase().contains(';jsessionid=');
    if (hasSemi) {
      debugPrint('SSO using system curl file for ;jsessionid= hop');
      return _androidRawGet(uri, headers);
    }
    final req = http.Request('GET', uri)
      ..followRedirects = false
      ..headers.addAll(headers);
    final streamed =
        await client.send(req).timeout(const Duration(seconds: 10));
    return http.Response.fromStream(streamed);
  }

  Future<http.Response> _androidRawGet(
    Uri uri,
    Map<String, String> headers,
  ) async {
    final raw = await _campusHttp.invokeMethod<dynamic>('get', {
      'url': uri.toString(),
      'headers': headers,
    }).timeout(const Duration(seconds: 40));
    if (raw is! Map) {
      throw const AuthException('教务原生请求返回格式异常。');
    }
    final status = raw['status'];
    final body = raw['body'];
    final headerMap = <String, String>{};
    final headersRaw = raw['headers'];
    if (headersRaw is Map) {
      headersRaw.forEach((key, value) {
        headerMap[key.toString().toLowerCase()] = value.toString();
      });
    }
    final setCookies = raw['setCookies'];
    if (setCookies is List && setCookies.isNotEmpty) {
      headerMap['set-cookie'] = setCookies.map((e) => e.toString()).join(', ');
    }
    final statusCode = status is int
        ? status
        : int.tryParse(status?.toString() ?? '') ?? 0;
    if (statusCode == 0) {
      throw const AuthException('教务原生请求无有效状态码。');
    }
    final bodyBytes = body is Uint8List
        ? body
        : body is List
            ? Uint8List.fromList(body.cast<int>())
            : Uint8List(0);
    return http.Response.bytes(bodyBytes, statusCode, headers: headerMap);
  }

  Future<http.Response> _send(
    http.Request request,
    Map<String, String> jar,
  ) async {
    // Follow every redirect ourselves so cookies from intermediate CAS/SSO
    // responses are captured before the next request is issued.
    request.followRedirects = false;
    request.headers.putIfAbsent('Connection', () => 'close');
    for (final entry in _browserHeaders.entries) {
      request.headers.putIfAbsent(entry.key, () => entry.value);
    }
    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
    debugPrint('HTTP ${request.method} ${request.url}');
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 18));
    debugPrint('HTTP ${request.method} ${request.url} -> ${response.statusCode}');
    _absorbCookies(response, jar);
    return http.Response.fromStream(response);
  }

  Future<http.Response> _clientRequest(http.Request request) async {
    return http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 18)),
    );
  }

  static void _absorbCookies(
    http.BaseResponse response,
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
      debugPrint(
        'cookie $name len=${value.length} '
        'shape=${value.replaceAll(RegExp(r'[A-Za-z0-9]'), 'x')} '
        'attrs=${raw.split(';').skip(1).map((e) => e.trim()).join('|')}',
      );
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
