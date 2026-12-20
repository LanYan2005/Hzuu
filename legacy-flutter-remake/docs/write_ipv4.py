from pathlib import Path

Path(r"D:/Agent_develop/Hzuu/lib/src/ipv4_http_client.dart").write_text(
    r'''import 'dart:async';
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
      return ConnectionTask.fromSocket(
        Future<Socket>.value(secure),
        secure.destroy,
      );
    }
    return ConnectionTask.fromSocket(Future<Socket>.value(raw), raw.destroy);
  };
  return IOClient(inner);
}
''',
    encoding="utf-8",
)
print("ok")
