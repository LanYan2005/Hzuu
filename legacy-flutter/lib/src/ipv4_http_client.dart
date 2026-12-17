import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

HttpClient _baseHttpClient() {
  final inner = HttpClient();
  inner.userAgent =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
  inner.idleTimeout = const Duration(seconds: 15);
  inner.connectionTimeout = const Duration(seconds: 8);
  inner.maxConnectionsPerHost = 2;
  inner.autoUncompress = true;
  return inner;
}

/// 教务 HTTP 等明文请求：系统默认连接栈，不做自定义 connectionFactory。
http.Client createPlainHttpClient() => IOClient(_baseHttpClient());

/// 强制 IPv4。HTTPS 在此完成 TLS（带 SNI）；HTTP 交给 HttpClient 接管明文 Socket。
http.Client createIpv4HttpClient() {
  final inner = _baseHttpClient();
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
      final raw = await Socket.connect(
        addr,
        port,
        timeout: const Duration(seconds: 10),
      );
      final secure = await SecureSocket.secure(raw, host: uri.host);
      return ConnectionTask.fromSocket(
        Future<Socket>.value(secure),
        () {},
      );
    }
    // HTTP：返回未完成的 ConnectionTask，让 HttpClient 正常管理生命周期。
    return Socket.startConnect(addr, port);
  };
  return IOClient(inner);
}
