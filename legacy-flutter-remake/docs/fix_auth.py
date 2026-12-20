from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")
bad = """final captchaRequired = await _requiresCaptcha(
      debugPrint('CAS checking captcha…');
        responseUri,
        account.trim(),
        jar,
      );"""
good = """debugPrint('CAS checking captcha…');
      final captchaRequired = await _requiresCaptcha(
        responseUri,
        account.trim(),
        jar,
      );
      debugPrint('CAS captcha done: $captchaRequired');"""
if bad not in t:
    raise SystemExit("bad block not found")
p.write_text(t.replace(bad, good, 1), encoding="utf-8")
print("auth fixed")

ipv4 = Path(r"D:/Agent_develop/Hzuu/lib/src/ipv4_http_client.dart")
ipv4.write_text(
    """import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// 学校 CAS/教务有 AAAA，但 IPv6 的 80/443 不可用。
/// Android 上 connectionFactory 若只返回明文 Socket，可能不再 TLS，
/// CAS 会回 `400 The plain HTTP request was sent to HTTPS port`。
/// HTTPS 在这里完成 SecureSocket.secure（带 SNI），并尽快释放连接。
http.Client createIpv4HttpClient() {
  final inner = HttpClient();
  inner.userAgent =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
  inner.idleTimeout = const Duration(seconds: 1);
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

    if (uri.scheme == 'https') {
      final completer = Completer<Socket>();
      final rawFuture = Socket.connect(addr, port);
      rawFuture.then((raw) async {
        try {
          final secure = await SecureSocket.secure(raw, host: uri.host);
          completer.complete(secure);
        } catch (error, stack) {
          raw.destroy();
          completer.completeError(error, stack);
        }
      }, onError: completer.completeError);
      return ConnectionTask.fromSocket(completer.future, () {
        rawFuture.then((s) => s.destroy(), onError: (_) {});
      });
    }
    return Socket.startConnect(addr, port);
  };
  return IOClient(inner);
}
""",
    encoding="utf-8",
)
print("ipv4 fixed")
