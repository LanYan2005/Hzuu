import 'package:http/http.dart' as http;

/// 内存 Cookie jar：吸收 Set-Cookie、拼装 Cookie 请求头。
///
/// 对齐原生 [CookieSupport]；CAS jar 与教务 jar 必须分开使用。
final _setCookieSplit = RegExp(r',(?=\s*[^;,=]+=)');

void absorbSetCookieHeaders(
  Iterable<String> setCookieHeaders,
  Map<String, String> jar,
) {
  for (final header in setCookieHeaders) {
    for (final raw in header.split(_setCookieSplit)) {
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
}

/// 从响应头吸收 Cookie（含合并后的 `set-cookie` 字符串）。
void absorbResponseCookies(http.BaseResponse response, Map<String, String> jar) {
  final values = <String>[];
  final single = response.headers['set-cookie'];
  if (single != null && single.isNotEmpty) {
    values.add(single);
  }
  // package:http 在部分平台会把多条 Set-Cookie 折成一条；再扫一遍 split。
  absorbSetCookieHeaders(values, jar);
}

/// 原生 curl 通道单独返回的 `setCookies` 列表。
void absorbSetCookieList(Iterable<String> setCookies, Map<String, String> jar) {
  absorbSetCookieHeaders(setCookies, jar);
}

String cookieHeader(Map<String, String> jar) =>
    jar.entries.map((e) => '${e.key}=${e.value}').join('; ');

/// SSO 桥只允许带教务会话相关 Cookie。
Map<String, String> teachingBridgeJar(Map<String, String> schoolJar) {
  final out = <String, String>{};
  final jsession = schoolJar['JSESSIONID'];
  final route = schoolJar['route'];
  if (jsession != null) out['JSESSIONID'] = jsession;
  if (route != null) out['route'] = route;
  return out;
}
