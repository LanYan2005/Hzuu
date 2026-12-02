import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hzu_timetable/main.dart';
import 'package:hzu_timetable/src/auth_service.dart';
import 'package:hzu_timetable/src/hzu_service_factory.dart';
import 'package:hzu_timetable/src/timetable_api.dart';
import 'package:hzu_timetable/src/timetable_data.dart';
import 'package:hzu_timetable/src/credential_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hzu_timetable/src/timetable_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('CAS AES-CBC/PKCS7 encrypts synthetic credentials', () {
    const salt = '1234567890abcdef';
    const password = 'SyntheticPass123!';
    final encrypted = CampusAuthService.encryptPasswordForTesting(
      password,
      salt,
    );
    expect(encrypted, matches(RegExp(r'^[A-Za-z0-9+/]+={0,2}$')));
    expect(base64Decode(encrypted).length, greaterThan(64));
    expect(encrypted, isNot(password));
  });

  testWidgets('campus login refuses to follow an HTTP ticket redirect', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final authClient = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.scheme, 'https');
      expect(request.url.host, 'authserver.hzxy.edu.cn');
      return http.Response(
        '',
        302,
        headers: {
          'location': 'http://jwglxt.hzxy.edu.cn/sso/jziotlogin?ticket=TEST',
        },
      );
    });
    final api = HzuTimetableApi(
      baseUri: Uri.parse('http://jwglxt.hzxy.edu.cn'),
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    await tester.pumpWidget(
      HzuApp(
        serviceFactory: HzuServiceFactory(timetableApi: api),
        authService: CampusAuthService(client: authClient),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'TEST_STUDENT');
    await tester.enterText(find.byType(TextField).at(1), 'TEST_PASSWORD');
    await tester.tap(find.text('使用校园账号登录'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('正在登录并读取课表…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('正在登录并读取课表…'), findsOneWidget);
    authClient.close();
  });

  test('campus login checks HTTPS but does not submit credentials', () async {
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      expect(request.method, 'GET');
      expect(request.url.toString(), CampusAuthService.loginUri);
      expect(request.body, isEmpty);
      expect(request.headers.containsKey('cookie'), isFalse);
      return http.Response('<html>CAS login</html>', 200);
    });
    final authService = CampusAuthService(client: client);

    await expectLater(
      authService.signIn(account: 'TEST_STUDENT', password: 'TEST_PASSWORD'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          contains('登录流程失败'),
        ),
      ),
    );
    expect(requestCount, 1);
    authService.close();
  });

  testWidgets('login defaults to campus login without a demo branch', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HzuApp(authService: _SuccessfulTestAuthService()));

    expect(find.text('贺州学院'), findsOneWidget);
    expect(find.text('使用校园账号登录'), findsOneWidget);
    expect(find.text('先看看演示课表'), findsNothing);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('账号'), findsOneWidget);
    expect(find.text('密码'), findsOneWidget);
  });

  test('maps the HAR timetable fields jc and jcor into section bounds', () {
    final week = const HzuTimetableParser().parse({
      'xsxx': {'XM': '测试同学', 'BJMC': '计算机班'},
      'xqjmcMap': {'1': '周一', '2': '周二'},
      'kbList': [
        {
          'kcmc': '测试课程',
          'cdmc': '教学楼 A · 101',
          'xm': '测试教师',
          'xqj': '3',
          'jc': '3-4',
          'jcor': '3-4',
          'kclbmc': '理论',
        },
        {'kcmc': '无效日期课程', 'xqj': '0', 'jc': '1-2'},
      ],
    }, monday: DateTime(2026, 9, 7));

    expect(week.lessonsAt(2), hasLength(1));
    expect(week.lessonsAt(2).single.firstPeriod, 3);
    expect(week.lessonsAt(2).single.lastPeriod, 4);
    expect(week.weekdays['1'], '周一');
    expect(week.studentName, '测试同学');
    expect(week.lessonsByDay.containsKey(-1), isFalse);
  });

  test(
    'API uses captured HTTP origin and rejects unauthenticated response',
    () async {
      expect(
        () => HzuTimetableApi(baseUri: Uri.parse('https://jwglxt.hzxy.edu.cn')),
        throwsArgumentError,
      );
      final unauthenticated = HzuTimetableApi(
        baseUri: Uri.parse('http://jwglxt.hzxy.edu.cn'),
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'kbList': <dynamic>[], 'xsxx': null}),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      await expectLater(
        unauthenticated.fetchWeek(
          week: 1,
          sessionCookie: 'JSESSIONID=test',
          yearCode: '2026',
          semesterCode: '3',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('失效'),
          ),
        ),
      );
      unauthenticated.close();

      final client = MockClient((request) async {
        expect(request.url.scheme, 'http');
        expect(request.url.host, 'jwglxt.hzxy.edu.cn');
        expect(request.url.path, '/jwglxt/kbcx/xskbcx_cxXsgrkb.html');
        expect(request.url.queryParameters['gnmkdm'], 'N253508');
        expect(request.method, 'POST');
        expect(request.headers['cookie'], 'NATIVE_SESSION=test-session');
        expect(request.bodyFields['xnm'], '2026');
        expect(request.bodyFields['xqm'], '3');
        expect(request.bodyFields['kzlx'], 'ck');
        return http.Response(
          jsonEncode({
            'xsxx': {'XM': 'API 测试同学'},
            'kbList': [
              {'kcmc': '课表 API 测试课', 'xqj': 1, 'jc': '1-2'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final api = HzuTimetableApi(
        baseUri: Uri.parse('http://jwglxt.hzxy.edu.cn'),
        client: client,
      );

      final week = await api.fetchWeek(
        week: 2,
        sessionCookie: 'NATIVE_SESSION=test-session',
        yearCode: '2026',
        semesterCode: '3',
      );
      expect(week.lessonsAt(0).single.name, '课表 API 测试课');
      expect(week.lessonsAt(0).single.firstPeriod, 1);
      expect(week.monday, DateTime(2026, 9, 14));
      api.close();
    },
  );

  test('session keeps persisted cookie on temporary network error', () async {
    final values = <String, String>{
      'campus_session_cookie': 'JSESSIONID=SAFE_TEST',
      'campus_session_year': '2026',
      'campus_session_semester': '3',
      'campus_session_start': '2026-09-07T00:00:00.000',
      'campus_session_weeks': '18',
      'campus_session_term': '测试学期',
    };
    final store = CredentialStore(storage: FlutterSecureStorage());
    // Test via a mocked method-channel implementation of secure storage.
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'read') return values[call.arguments['key']];
          if (call.method == 'write') {
            values[call.arguments['key']] = call.arguments['value'];
            return null;
          }
          if (call.method == 'delete') {
            values.remove(call.arguments['key']);
            return null;
          }
          return null;
        });
    final session = TimetableSession(
      serviceFactory: HzuServiceFactory(),
      sessionStore: store,
      timetableApi: HzuTimetableApi(
        baseUri: Uri.parse('http://jwglxt.hzxy.edu.cn'),
        client: MockClient((_) async => http.Response('', 503)),
      ),
    );
    await expectLater(session.restoreSession(), throwsA(isA<AuthException>()));
    expect(values['campus_session_cookie'], 'JSESSIONID=SAFE_TEST');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('session rejects raw CAS and web tickets', () {
    final session = TimetableSession(
      serviceFactory: HzuServiceFactory(),
      timetableApi: HzuTimetableApi(
        baseUri: Uri.parse('http://jwglxt.hzxy.edu.cn'),
        client: MockClient((_) async => http.Response('{}', 200)),
      ),
    );
    expect(
      () => session.installVerifiedSession(
        sessionCookie: 'CASTGC=CAPTURED_TICKET',
        yearCode: '2026',
        semesterCode: '3',
        semesterStart: DateTime(2026, 9, 7),
        semesterWeeks: 18,
        termLabel: '演示学期',
      ),
      throwsArgumentError,
    );
    session.dispose();
  });
}

class _SuccessfulTestAuthService extends CampusAuthService {
  @override
  Future<void> signIn({
    required String account,
    required String password,
    String captcha = '',
  }) async {
    sessionCookie = 'JSESSIONID=TEST_SESSION';
    yearCode = '2026';
    semesterCode = '3';
    initialWeek = null;
  }

  @override
  String? sessionCookie;
  @override
  String? yearCode;
  @override
  String? semesterCode;
  @override
  TimetableWeek? initialWeek;
}
