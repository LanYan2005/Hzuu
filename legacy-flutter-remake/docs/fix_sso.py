from pathlib import Path

# --- ipv4 client: safer timeouts, no 1s idle ---
Path(r"D:/Agent_develop/Hzuu/lib/src/ipv4_http_client.dart").write_text(
    """import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// 强制 IPv4；HTTPS 必须在此完成 TLS（带 SNI），避免明文打到 443。
http.Client createIpv4HttpClient() {
  final inner = HttpClient();
  inner.userAgent =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
  inner.idleTimeout = const Duration(seconds: 30);
  inner.connectionTimeout = const Duration(seconds: 10);
  inner.maxConnectionsPerHost = 2;
  inner.connectionFactory = (uri, proxyHost, proxyPort) async {
    if (proxyHost != null) {
      return Socket.startConnect(proxyHost, proxyPort ?? 80);
    }
    final addresses = await InternetAddress.lookup(
      uri.host,
      type: InternetAddressType.IPv4,
    );
    if (addresses.isEmpty) {
      throw SocketException('No IPv4 address for ${uri.host}');
    }
    final addr = addresses.first;
    final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
    final raw = await Socket.connect(
      addr,
      port,
      timeout: const Duration(seconds: 10),
    );
    if (uri.scheme == 'https') {
      final secure = await SecureSocket.secure(raw, host: uri.host);
      return ConnectionTask.fromSocket(secure, secure.destroy);
    }
    return ConnectionTask.fromSocket(raw, raw.destroy);
  };
  return IOClient(inner);
}
""",
    encoding="utf-8",
)
print("ipv4 written")

# --- auth_service: log raw Location; recreate client before SSO ---
p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

old = """      // Follow the HTTP SSO bridge, including the ;jsessionid redirect and
      // ticketlogin exchange. Never forward CAS cookies to the teaching host.
      final schoolJar = <String, String>{};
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

new = """      // Follow the HTTP SSO bridge, including the ;jsessionid redirect and
      // ticketlogin exchange. Never forward CAS cookies to the teaching host.
      // CAS 段用完后换新 Client，避免 HTTPS 连接池影响后续明文 HTTP。
      _client.close();
      // ignore: join_return_with_assignment
      // Recreate through the same factory used in the constructor.
      // (CampusAuthService keeps a single client field.)
      // ignore: invalid_use_of_visible_for_testing_member
      final schoolJar = <String, String>{};
      responseUri = _normalizeTeachingUri(next, schoolJar);
      for (var hop = 0; hop < 8; hop++) {
        responseUri = _normalizeTeachingUri(responseUri, schoolJar);
        debugPrint('SSO hop $hop -> $responseUri jar=${_cookieHeader(schoolJar)}');
        response = await _send(
          http.Request('GET', responseUri)
            ..headers['Accept'] = 'text/html'
            ..headers['Connection'] = 'close',
          schoolJar,
        );
        if (!_isRedirect(response.statusCode)) break;
        final location = response.headers['location'];
        debugPrint('SSO hop $hop location=$location');
        if (location == null || location.isEmpty) break;
        next = _resolveLocation(responseUri, response);
        if (next.host != teachingHost || next.scheme != 'http') {
          throw const AuthException('教务系统重定向离开 HAR 中的 HTTP 服务。');
        }
        responseUri = next;
      }"""

# The close() also nulls session - bad. Don't call _client.close() that clears state.
# Instead replace client field only.

# Find if _client is final
if "final http.Client _client" in t:
    t = t.replace("final http.Client _client;", "http.Client _client;", 1)
    print("client field now mutable")

old = """      // Follow the HTTP SSO bridge, including the ;jsessionid redirect and
      // ticketlogin exchange. Never forward CAS cookies to the teaching host.
      final schoolJar = <String, String>{};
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

new = """      // Follow the HTTP SSO bridge, including the ;jsessionid redirect and
      // ticketlogin exchange. Never forward CAS cookies to the teaching host.
      // CAS 段结束后换新 IPv4 Client，避免连接池把后续 HTTP 卡住。
      final oldClient = _client;
      _client = createIpv4HttpClient();
      oldClient.close();
      final schoolJar = <String, String>{};
      responseUri = _normalizeTeachingUri(next, schoolJar);
      for (var hop = 0; hop < 8; hop++) {
        responseUri = _normalizeTeachingUri(responseUri, schoolJar);
        debugPrint('SSO hop $hop -> $responseUri jar=${_cookieHeader(schoolJar)}');
        response = await _send(
          http.Request('GET', responseUri)..headers['Accept'] = 'text/html',
          schoolJar,
        );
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
      }"""

if old not in t:
    # try CRLF
    old_cr = old.replace("\n", "\r\n")
    new_cr = new.replace("\n", "\r\n")
    if old_cr in t:
        t = t.replace(old_cr, new_cr, 1)
        print("sso patched CRLF")
    else:
        print("SSO block NOT FOUND")
        idx = t.find("Follow the HTTP SSO bridge")
        print(repr(t[idx : idx + 200]))
else:
    t = t.replace(old, new, 1)
    print("sso patched")

p.write_text(t, encoding="utf-8")
print("auth written")
