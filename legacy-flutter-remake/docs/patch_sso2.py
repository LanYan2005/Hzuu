from pathlib import Path
import re

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

# Ensure normalize strips path jsessionid into cookie
t2 = re.sub(
    r"static Uri _normalizeTeachingUri\(Uri uri, Map<String, String> jar\) \{[\s\S]*?\n  \}",
    '''static Uri _normalizeTeachingUri(Uri uri, Map<String, String> jar) {
    final path = uri.path;
    final marker = ';jsessionid=';
    final idx = path.toLowerCase().indexOf(marker);
    if (idx < 0) return uri;
    var token = path.substring(idx + marker.length);
    final cut = token.indexOf(';');
    if (cut >= 0) token = token.substring(0, cut);
    if (token.isNotEmpty) jar['JSESSIONID'] = token;
    // Android 上带 ;jsessionid= 的 path 请求会挂死，统一改 Cookie。
    return uri.replace(path: path.substring(0, idx));
  }''',
    t,
    count=1,
)
if t2 == t:
    print("normalize unchanged - check manually")
else:
    t = t2
    print("normalize stripped")

# Replace SSO loop body with per-hop fresh client + JSESSIONID-only cookie
old = None
# Find the for-loop
start = t.find("for (var hop = 0; hop < 8; hop++) {")
if start < 0:
    raise SystemExit("loop not found")
# find matching end of for - next "final cookie = _cookieHeader(schoolJar);"
end = t.find("final cookie = _cookieHeader(schoolJar);", start)
if end < 0:
    raise SystemExit("loop end not found")

new_loop = '''for (var hop = 0; hop < 8; hop++) {
        responseUri = _normalizeTeachingUri(responseUri, schoolJar);
        // 每跳换新连接，只带 JSESSIONID，避免 route 粘滞到僵死节点。
        final hopJar = <String, String>{
          if (schoolJar['JSESSIONID'] != null)
            'JSESSIONID': schoolJar['JSESSIONID']!,
        };
        debugPrint(
          'SSO hop $hop -> $responseUri jar=${_cookieHeader(hopJar)}',
        );
        final hopClient = createIpv4HttpClient();
        try {
          final ssoReq = http.Request('GET', responseUri)
            ..followRedirects = false
            ..headers.addAll({
              'Accept':
                  'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
              'Connection': 'close',
              'Referer': hop == 0
                  ? 'https://authserver.hzxy.edu.cn/authserver/login'
                  : 'http://jwglxt.hzxy.edu.cn/sso/jziotlogin',
            });
          if (hopJar.isNotEmpty) {
            ssoReq.headers['Cookie'] = _cookieHeader(hopJar);
          }
          debugPrint('HTTP ${ssoReq.method} ${ssoReq.url}');
          final streamed = await hopClient
              .send(ssoReq)
              .timeout(const Duration(seconds: 12));
          debugPrint(
            'HTTP ${ssoReq.method} ${ssoReq.url} -> ${streamed.statusCode}',
          );
          _absorbCookies(streamed, schoolJar);
          response = await http.Response.fromStream(streamed);
        } finally {
          hopClient.close();
        }
        if (!_isRedirect(response.statusCode)) {
          debugPrint('SSO hop $hop final status=${response.statusCode}');
          break;
        }
        final location = response.headers['location'];
        debugPrint('SSO hop $hop location=$location');
        if (location == null || location.isEmpty) break;
        next = _resolveLocation(responseUri, response);
        if (next.host != teachingHost || next.scheme != 'http') {
          throw const AuthException('教务系统重定向离开 HAR 中的 HTTP 服务。');
        }
        responseUri = next;
      }

      '''

t = t[:start] + new_loop + t[end:]
p.write_text(t, encoding="utf-8")
print("loop replaced, file len", len(t))
