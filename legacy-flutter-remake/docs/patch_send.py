from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")
old = """  Future<http.Response> _send(
    http.Request request,
    Map<String, String> jar,
  ) async {
    // Follow every redirect ourselves so cookies from intermediate CAS/SSO
    // responses are captured before the next request is issued.
    request.followRedirects = false;
    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
"""
new = """  Future<http.Response> _send(
    http.Request request,
    Map<String, String> jar,
  ) async {
    // Follow every redirect ourselves so cookies from intermediate CAS/SSO
    // responses are captured before the next request is issued.
    request.followRedirects = false;
    for (final entry in _browserHeaders.entries) {
      request.headers.putIfAbsent(entry.key, () => entry.value);
    }
    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
"""
if old not in t:
    raise SystemExit("send pattern not found")
p.write_text(t.replace(old, new, 1), encoding="utf-8")
print("send patched")
