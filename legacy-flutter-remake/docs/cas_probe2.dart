import 'package:hzu_timetable/src/ipv4_http_client.dart';
import 'package:http/http.dart' as http;

void main() async {
  final service = Uri(scheme: 'http', host: 'jwglxt.hzxy.edu.cn', path: '/sso/jziotlogin').toString();
  final u = Uri.parse('https://authserver.hzxy.edu.cn/authserver/login').replace(queryParameters: {'service': service});
  final c = createIpv4HttpClient();
  final res = await c.send(http.Request('GET', u)..headers['Accept'] = 'text/html').timeout(const Duration(seconds: 18));
  final body = await res.stream.bytesToString();
  print('status=${res.statusCode} len=${body.length}');
  print(body.substring(0, 80).replaceAll('\n', ' '));
  c.close();
}
