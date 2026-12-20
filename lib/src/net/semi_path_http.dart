import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'http_clients.dart';

/// `;jsessionid=` hop：经 Android MethodChannel 调系统 curl。
///
/// 通道名与旧 Flutter / 计划文档一致：`hzuu/campus_http`。
class SemiPathHttp {
  SemiPathHttp._();

  static const MethodChannel _channel = MethodChannel('hzuu/campus_http');

  /// 对 [url] 发 GET。请传**原始 URL 字符串**，勿先剥 `;jsessionid=`。
  static Future<http.Response> get(
    String url, {
    Map<String, String> headers = const {},
  }) async {
    assert(
      hasSemiJsessionId(url),
      'SemiPathHttp is only for ;jsessionid= hops',
    );
    debugPrint('SSO using system curl for ;jsessionid= hop');
    final raw = await _channel.invokeMethod<dynamic>('get', {
      'url': url,
      'headers': headers,
    }).timeout(const Duration(seconds: 40));
    if (raw is! Map) {
      throw StateError('教务原生请求返回格式异常。');
    }

    final status = raw['status'];
    final statusCode = status is int
        ? status
        : int.tryParse(status?.toString() ?? '') ?? 0;
    if (statusCode == 0) {
      throw StateError('教务原生请求无有效状态码。');
    }

    final body = raw['body'];
    final bodyBytes = body is Uint8List
        ? body
        : body is List
            ? Uint8List.fromList(body.cast<int>())
            : Uint8List(0);

    final headerMap = <String, String>{};
    final headersRaw = raw['headers'];
    if (headersRaw is Map) {
      headersRaw.forEach((key, value) {
        headerMap[key.toString().toLowerCase()] = value.toString();
      });
    }

    final setCookies = raw['setCookies'];
    if (setCookies is List && setCookies.isNotEmpty) {
      // package:http 只有一条 set-cookie 槽；用逗号拼接供 cookie_jar 再拆。
      headerMap['set-cookie'] =
          setCookies.map((e) => e.toString()).join(', ');
    }

    debugPrint(
      'rawGet status=$statusCode '
      'location=${headerMap['location']?.split('?').first}',
    );
    return http.Response.bytes(bodyBytes, statusCode, headers: headerMap);
  }
}
