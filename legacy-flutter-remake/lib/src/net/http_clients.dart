import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// 与原生 [HttpClients.BROWSER_UA] 对齐。
const String browserUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36 NetType/';

const Map<String, String> browserHeaders = {
  'User-Agent': browserUserAgent,
  'Accept':
      'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
  'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
};

HttpClient _baseHttpClient() {
  final inner = HttpClient();
  inner.userAgent = browserUserAgent;
  inner.idleTimeout = const Duration(seconds: 15);
  inner.connectionTimeout = const Duration(seconds: 8);
  inner.maxConnectionsPerHost = 2;
  inner.autoUncompress = true;
  return inner;
}

/// 教务 HTTP 等明文请求：系统默认连接栈。
http.Client createPlainHttpClient() => IOClient(_baseHttpClient());

/// CAS 等 HTTPS：强制 IPv4，TLS 带 SNI。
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
    return Socket.startConnect(addr, port);
  };
  return IOClient(inner);
}

/// 判断 URL / path 是否含 `;jsessionid=`（不区分大小写）。
bool hasSemiJsessionId(String urlOrPath) =>
    urlOrPath.toLowerCase().contains(';jsessionid=');

/// 从原始 URL 字符串解析 [Uri]，尽量保留 path 中的 `;jsessionid=`。
///
/// 调用方在发 curl / OkHttp 等价请求时应优先传 **原始字符串**，
/// 避免二次 `Uri` 重建导致 path 规范化。
Uri parseRequestUri(String url) => Uri.parse(url);
