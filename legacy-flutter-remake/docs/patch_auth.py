from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

if "show visibleForTesting" in t and "debugPrint" not in t.split("visibleForTesting")[0][-80:]:
    t = t.replace(
        "show visibleForTesting",
        "show debugPrint, visibleForTesting",
    )

browser_headers = """
  static const _browserHeaders = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
  };
"""

if "_browserHeaders" not in t:
    t = t.replace(
        "static const loginUri = 'https://authserver.hzxy.edu.cn/authserver/login';",
        "static const loginUri = 'https://authserver.hzxy.edu.cn/authserver/login';"
        + browser_headers,
    )

old_get = """      var response = await _send(
        http.Request('GET', initialUri)..headers['Accept'] = 'text/html',
        jar,
      );"""
new_get = """      var response = await _send(
        http.Request('GET', initialUri)..headers.addAll(_browserHeaders),
        jar,
      );
      debugPrint('CAS GET $initialUri -> ${response.statusCode}');"""
if old_get in t:
    t = t.replace(old_get, new_get)

old_redir = """        response = await _send(
          http.Request('GET', responseUri)..headers['Accept'] = 'text/html',
          jar,
        );"""
new_redir = """        response = await _send(
          http.Request('GET', responseUri)..headers.addAll(_browserHeaders),
          jar,
        );
        debugPrint('CAS redirect GET $responseUri -> ${response.statusCode}');"""
# Only replace the first occurrence (login page redirect), leave others if identical later
if old_redir in t:
    t = t.replace(old_redir, new_redir, 1)

old_err = """      if (response.statusCode != 200) {
        throw AuthException('获取 CAS 登录页失败（${response.statusCode}）。');
      }"""
new_err = """      if (response.statusCode != 200) {
        final snippet = utf8
            .decode(response.bodyBytes, allowMalformed: true)
            .replaceAll(RegExp(r'\\s+'), ' ');
        final cut = snippet.length < 180 ? snippet : snippet.substring(0, 180);
        debugPrint('CAS login page failed: ${response.statusCode} uri=$responseUri body=$cut');
        throw AuthException('获取 CAS 登录页失败（${response.statusCode}）。');
      }"""
if old_err in t:
    t = t.replace(old_err, new_err)

# Skip empty Set-Cookie values like CASTGC=
old_cookie = """      final name = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1).trim();
      if (name.isEmpty) continue;
      jar[name] = value;"""
# Find actual cookie parse block
import re
m = re.search(
    r"final name = pair\.substring\(0, separator\)\.trim\(\);\s*"
    r"final value = pair\.substring\(separator \+ 1\)\.trim\(\);\s*"
    r"(?:if \(name\.isEmpty\) continue;\s*)?"
    r"jar\[name\] = value;",
    t,
)
if m and "if (value.isEmpty)" not in m.group(0):
    t = t.replace(
        m.group(0),
        """final name = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1).trim();
      if (name.isEmpty) continue;
      if (value.isEmpty) {
        jar.remove(name);
        continue;
      }
      jar[name] = value;""",
    )

p.write_text(t, encoding="utf-8")
print("patched ok")
print("has browser headers", "_browserHeaders" in t)
print("has debugPrint CAS", "CAS GET" in t)
