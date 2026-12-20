from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

old = """    request.followRedirects = false;
    for (final entry in _browserHeaders.entries) {
      request.headers.putIfAbsent(entry.key, () => entry.value);
    }
    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 18));
"""

# tolerate either with or without browser header loop
candidates = [
    old,
    """    request.followRedirects = false;
    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 18));
""",
]

new_suffix = """    request.followRedirects = false;
    for (final entry in _browserHeaders.entries) {
      request.headers.putIfAbsent(entry.key, () => entry.value);
    }
    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
    debugPrint('HTTP ${request.method} ${request.url}');
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 18));
    debugPrint('HTTP ${request.method} ${request.url} -> ${response.statusCode}');
"""

# If browser loop missing, still insert logs around send
simple_old = """    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 18));
    _absorbCookies(response, jar);"""

simple_new = """    if (jar.isNotEmpty) request.headers['Cookie'] = _cookieHeader(jar);
    debugPrint('HTTP ${request.method} ${request.url}');
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 18));
    debugPrint('HTTP ${request.method} ${request.url} -> ${response.statusCode}');
    _absorbCookies(response, jar);"""

if "HTTP ${request.method}" in t or "HTTP $request.method" in t or "debugPrint('HTTP ${request.method}" in t:
    # dart source uses ${}
    pass

if "debugPrint('HTTP \${request.method}" in t.replace("$", "\\$"):
    print("already?")

if "debugPrint('HTTP ${request.method} ${request.url}');" in t:
    print("already logged")
else:
    if simple_old in t:
        t = t.replace(simple_old, simple_new, 1)
        print("patched simple")
    else:
        print("simple_old missing")
        idx = t.find("Future<http.Response> _send")
        print(repr(t[idx:idx+700]))

# Also log redirect target after POST
needle = "var next = _resolveLocation(postUri, response);"
insert = "var next = _resolveLocation(postUri, response);\n      debugPrint('CAS POST location -> $next');"
if "CAS POST location" not in t and needle in t:
    t = t.replace(needle, insert, 1)
    print("location log ok")

p.write_text(t, encoding="utf-8")
print("done")
