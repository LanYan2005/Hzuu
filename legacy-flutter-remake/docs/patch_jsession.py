from pathlib import Path
import re

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

# Ensure helper exists
if "_normalizeTeachingUri" not in t:
    helper = '''
  /// Tomcat 常把 JSESSIONID 嵌进 path（;jsessionid=...）。
  /// 该形式在部分 Android HTTP 链路上会一直挂起，改为 path + Cookie。
  static Uri _normalizeTeachingUri(Uri uri, Map<String, String> jar) {
    final path = uri.path;
    final marker = ';jsessionid=';
    final idx = path.toLowerCase().indexOf(marker);
    if (idx < 0) return uri;
    var token = path.substring(idx + marker.length);
    final cut = token.indexOf(';');
    if (cut >= 0) token = token.substring(0, cut);
    if (token.isNotEmpty) jar['JSESSIONID'] = token;
    return uri.replace(path: path.substring(0, idx));
  }

'''
    t = t.replace("  Future<http.Response> _send(", helper + "  Future<http.Response> _send(", 1)
    print("helper added")
else:
    print("helper ok")

old = """      final schoolJar = <String, String>{};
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
      }"""

new = """      final schoolJar = <String, String>{};
      responseUri = _normalizeTeachingUri(next, schoolJar);
      for (var hop = 0; hop < 8; hop++) {
        responseUri = _normalizeTeachingUri(responseUri, schoolJar);
        debugPrint('SSO hop $hop -> $responseUri');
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
      }"""

# Normalize newlines for match
def norm(s: str) -> str:
    return s.replace("\r\n", "\n")

tn = norm(t)
if "SSO hop $hop" in tn or "SSO hop $" in t:
    print("loop already patched")
elif norm(old) in tn:
    tn = tn.replace(norm(old), norm(new), 1)
    # write with \\n to be consistent with repo - keep \\n
    p.write_text(tn, encoding="utf-8", newline="\n")
    print("loop patched")
else:
    # fuzzy: find by markers
    m = re.search(
        r"final schoolJar = <String, String>\{\};.*?responseUri = next;\s*for \(var hop = 0; hop < 8; hop\+\+\) \{.*?\n      \}",
        tn,
        flags=re.S,
    )
    if not m:
        raise SystemExit("loop not found")
    tn = tn[: m.start()] + norm(new) + tn[m.end() :]
    p.write_text(tn, encoding="utf-8", newline="\n")
    print("loop patched fuzzy")

print("done")
