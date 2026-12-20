import 'package:flutter_test/flutter_test.dart';
import 'package:hzu_timetable/src/net/cookie_jar.dart';

void main() {
  test('absorbSetCookieHeaders keeps last value per name', () {
    final jar = <String, String>{};
    absorbSetCookieHeaders(
      [
        'JSESSIONID=abc; Path=/; HttpOnly',
        'route=1, CASTGC=ticket; Path=/',
      ],
      jar,
    );
    expect(jar['JSESSIONID'], 'abc');
    expect(jar['route'], '1');
    expect(jar['CASTGC'], 'ticket');
  });

  test('empty value removes cookie', () {
    final jar = <String, String>{'JSESSIONID': 'abc'};
    absorbSetCookieHeaders(['JSESSIONID=; Path=/'], jar);
    expect(jar.containsKey('JSESSIONID'), isFalse);
  });

  test('teachingBridgeJar only keeps JSESSIONID and route', () {
    final bridge = teachingBridgeJar({
      'JSESSIONID': 'x',
      'route': 'y',
      'CASTGC': 'nope',
    });
    expect(bridge.keys.toList()..sort(), ['JSESSIONID', 'route']);
  });

  test('cookieHeader joins with semicolon', () {
    expect(
      cookieHeader({'a': '1', 'b': '2'}),
      'a=1; b=2',
    );
  });
}
