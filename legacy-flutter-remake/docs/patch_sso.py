from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

# 1) Keep ;jsessionid in path for the request; still copy token into cookie jar.
old_norm = '''  static Uri _normalizeTeachingUri(Uri uri, Map<String, String> jar) {
    final path = uri.path;
    final marker = ';jsessionid=';
    final idx = path.toLowerCase().indexOf(marker);
    if (idx < 0) return uri;
    var token = path.substring(idx + marker.length);
    final cut = token.indexOf(';');
    if (cut >= 0) token = token.substring(0, cut);
    if (token.isNotEmpty) jar['JSESSIONID'] = token;
    return uri.replace(path: path.substring(0, idx));
  }'''

new_norm = '''  static Uri _normalizeTeachingUri(Uri uri, Map<String, String> jar) {
    final path = uri.path;
    final marker = ';jsessionid=';
    final idx = path.toLowerCase().indexOf(marker);
    if (idx < 0) return uri;
    var token = path.substring(idx + marker.length);
    final cut = token.indexOf(';');
    if (cut >= 0) token = token.substring(0, cut);
    // Tomcat 接受 Cookie 或 path 参数；两处都保留，避免只剥 path 后服务端挂死。
    if (token.isNotEmpty) jar['JSESSIONID'] = token;
    return uri;
  }'''

if old_norm in t:
    t = t.replace(old_norm, new_norm)
    print("normalize patched")
elif "两处都保留" in t:
    print("normalize already patched")
else:
    print("normalize pattern missing")

# 2) Log raw location (already may exist)
if "SSO hop $hop location=" not in t and "debugPrint('SSO hop $hop location=$location');" not in t:
    old = """        final location = response.headers['location'];
        if (location == null || location.isEmpty) break;
        next = _resolveLocation(responseUri, response);"""
    new = """        final location = response.headers['location'];
        debugPrint('SSO hop $hop raw location=$location');
        if (location == null || location.isEmpty) break;
        next = _resolveLocation(responseUri, response);
        debugPrint('SSO hop $hop resolved=$next');"""
    if old in t:
        t = t.replace(old, new, 1)
        print("location log patched")
    else:
        print("location log pattern missing")
else:
    print("location log ok")

# 3) Shorter timeout on SSO HTTP specifically - change _send to accept optional timeout
# Instead: after CAS client swap, use 12s by wrapping - skip for now

p.write_text(t, encoding="utf-8")
print("done")
