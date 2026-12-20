import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_exception.dart';
import '../auth/campus_auth_service.dart';
import '../net/http_clients.dart';

/// 正方教务通用分页 POST（通知 / 成绩 / 考试 / 空教室共用壳）。
class CampusPagedClient {
  CampusPagedClient({
    Uri? baseUri,
    http.Client? client,
  })  : baseUri = baseUri ?? CampusAuthService.defaultTeachingBaseUri,
        _client = client ?? createIpv4HttpClient() {
    if (this.baseUri.scheme != 'http' ||
        this.baseUri.host != CampusAuthService.teachingHost ||
        this.baseUri.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        this.baseUri,
        'baseUri',
        'Expected the HAR-confirmed HTTP teaching-system origin.',
      );
    }
  }

  final Uri baseUri;
  final http.Client _client;
  bool _closed = false;

  Future<Map<String, dynamic>> postPage({
    required String pathAndQuery,
    required String sessionCookie,
    required Map<String, String> form,
    required String serviceLabel,
  }) async {
    if (sessionCookie.trim().isEmpty) {
      throw const AuthException('登录会话已过期，请重新登录。');
    }

    final uri = pathAndQuery.startsWith('http')
        ? Uri.parse(pathAndQuery)
        : baseUri.resolve(pathAndQuery.startsWith('/')
            ? pathAndQuery
            : '/$pathAndQuery');
    if (uri.host != CampusAuthService.teachingHost) {
      throw AuthException('$serviceLabel 主机不在已确认的教务服务范围内。');
    }

    late final http.Response response;
    try {
      final request = http.Request('POST', uri)
        ..followRedirects = false
        ..headers.addAll({
          ...browserHeaders,
          'Accept': 'application/json, text/javascript, */*; q=0.01',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          'X-Requested-With': 'XMLHttpRequest',
          'Cookie': sessionCookie,
          'Referer': '$baseUri/jwglxt/',
        })
        ..bodyFields = form;
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 18));
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw AuthException('获取$serviceLabel 失败，请检查网络后重试。');
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        response.statusCode == 302) {
      throw AuthException('登录状态已失效，请重新登录后再查看$serviceLabel。');
    }
    if (response.statusCode != 200) {
      throw AuthException('$serviceLabel 服务暂时不可用（${response.statusCode}）。');
    }
    if (!_looksLikeJson(response)) {
      throw AuthException('$serviceLabel 返回非 JSON 页面，请确认登录状态。');
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) {
        throw const FormatException();
      }
      return Map<String, dynamic>.from(decoded);
    } on FormatException {
      throw AuthException('$serviceLabel 数据格式异常，请稍后重试。');
    }
  }

  static bool _looksLikeJson(http.Response response) {
    final type = response.headers['content-type'] ?? '';
    if (type.toLowerCase().contains('json')) return true;
    final prefix = utf8
        .decode(response.bodyBytes.take(64).toList(), allowMalformed: true)
        .trimLeft();
    return prefix.startsWith('{') || prefix.startsWith('[');
  }

  static Map<String, String> pagingForm({
    int page = 1,
    int pageSize = 15,
    String sortName = ' ',
    String sortOrder = 'desc',
    int time = 0,
    Map<String, String> extra = const {},
  }) {
    return {
      '_search': 'false',
      'nd': DateTime.now().millisecondsSinceEpoch.toString(),
      'queryModel.showCount': pageSize.toString(),
      'queryModel.currentPage': page.clamp(1, 9999).toString(),
      'queryModel.sortName': sortName,
      'queryModel.sortOrder': sortOrder,
      'time': time.toString(),
      ...extra,
    };
  }

  static List<dynamic> itemsOf(Map<String, dynamic> json) {
    final items = json['items'];
    if (items is List) return items;
    return const [];
  }

  static int totalOf(Map<String, dynamic> json, {int fallback = 0}) {
    final total = json['totalResult'];
    if (total is int) return total;
    if (total is String) return int.tryParse(total) ?? fallback;
    return fallback;
  }

  static int intOf(Map<String, dynamic> json, String key, int fallback) {
    final v = json[key];
    if (v is int) return v;
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _client.close();
  }
}
