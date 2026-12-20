from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")
old = "throw AuthException('获取 CAS 登录页失败（${response.statusCode}）。');"
new = "throw AuthException('获取 CAS 登录页失败（${response.statusCode}）：$cut');"
if old not in t:
    raise SystemExit("pattern not found")
p.write_text(t.replace(old, new, 1), encoding="utf-8")
print("patched")

# Harden IPv4 client: TCP to IPv4 then let HttpClient secure with SNI host.
ipv4 = Path(r"D:/Agent_develop/Hzuu/lib/src/ipv4_http_client.dart")
ipv4.write_text(
    '''import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// 学校 CAS/教务域名有 AAAA，但 IPv6 上 80/443 不可用；
/// 强制 IPv4，并用浏览器 UA，避免部分机型超时或被 CAS 直接 400。
http.Client createIpv4HttpClient() {
  final inner = HttpClient();
  inner.userAgent =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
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
    // 连 IPv4 地址；HTTPS 升级时 HttpClient 仍会按 uri.host 做 SNI。
    return Socket.startConnect(addresses.first, uri.port);
  };
  return IOClient(inner);
}
''',
    encoding="utf-8",
)
print("ipv4 rewritten")
