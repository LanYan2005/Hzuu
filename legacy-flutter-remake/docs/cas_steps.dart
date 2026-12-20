import 'package:hzu_timetable/src/ipv4_http_client.dart';
import 'package:http/http.dart' as http;

Future<void> step(String name, Future<void> Function() fn) async {
  final sw = Stopwatch()..start();
  try {
    await fn();
    print('OK $name ${sw.elapsedMilliseconds}ms');
  } catch (e) {
    print('FAIL $name ${sw.elapsedMilliseconds}ms $e');
    rethrow;
  }
}

void main() async {
  final c = createIpv4HttpClient();
  final jar = <String, String>{};
  final service = Uri(scheme: 'http', host: 'jwglxt.hzxy.edu.cn', path: '/sso/jziotlogin').toString();
  final login = Uri.parse('https://authserver.hzxy.edu.cn/authserver/login').replace(queryParameters: {'service': service});
  late http.StreamedResponse res;
  await step('GET login', () async {
    final r = http.Request('GET', login)..headers['Accept'] = 'text/html';
    res = await c.send(r).timeout(const Duration(seconds: 18));
    print('  status=${res.statusCode}');
    await res.stream.drain();
  });
  await step('GET captcha', () async {
    final u = Uri.parse('https://authserver.hzxy.edu.cn/authserver/checkNeedCaptcha.htl').replace(queryParameters: {'username': '2430821025'});
    final r = http.Request('GET', u)..headers['Accept'] = 'application/json';
    final out = await c.send(r).timeout(const Duration(seconds: 18));
    final body = await out.stream.bytesToString();
    print('  status=${out.statusCode} body=$body');
  });
  await step('GET login again', () async {
    final r = http.Request('GET', login)..headers['Accept'] = 'text/html';
    final out = await c.send(r).timeout(const Duration(seconds: 18));
    print('  status=${out.statusCode}');
    await out.stream.drain();
  });
  c.close();
}
