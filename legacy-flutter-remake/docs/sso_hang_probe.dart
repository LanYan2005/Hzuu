import 'package:hzu_timetable/src/ipv4_http_client.dart';
import 'package:http/http.dart' as http;

Future<void> hit(String label, Uri u) async {
  final c = createIpv4HttpClient();
  final sw = Stopwatch()..start();
  try {
    final res = await c.send(http.Request('GET', u)..headers['Accept']='text/html')
        .timeout(const Duration(seconds: 8));
    print('$label -> ${res.statusCode} in ${sw.elapsedMilliseconds}ms');
    await res.stream.drain();
  } catch (e) {
    print('$label FAIL ${sw.elapsedMilliseconds}ms $e');
  }
  c.close();
}

void main() async {
  await hit('plain', Uri.parse('http://jwglxt.hzxy.edu.cn/sso/jziotlogin'));
  await hit('semi', Uri.parse('http://jwglxt.hzxy.edu.cn/sso/jziotlogin;jsessionid=TEST123'));
  await hit('encoded', Uri.parse('http://jwglxt.hzxy.edu.cn/sso/jziotlogin%3Bjsessionid%3DTEST123'));
}
