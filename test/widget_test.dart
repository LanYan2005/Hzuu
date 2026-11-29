import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hzu_timetable/main.dart';
import 'package:hzu_timetable/src/auth_service.dart';
import 'package:hzu_timetable/src/hzu_service_factory.dart';
import 'package:hzu_timetable/src/timetable_api.dart';
import 'package:hzu_timetable/src/timetable_data.dart';
import 'package:hzu_timetable/src/timetable_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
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
      baseUri: Uri.parse('https://jwglxt.hzxy.edu.cn'),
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
    await tester.pumpAndSettle();

    expect(find.textContaining('学校认证服务返回了 HTTP 跳转'), findsOneWidget);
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
          contains('账号密码没有提交'),
        ),
      ),
    );
    expect(requestCount, 1);
    authService.close();
  });

  testWidgets('demo mode shows sample course only after explicit selection', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      HzuApp(
        authService: _SuccessfulTestAuthService(),
        demoRepository: _TestDemoRepository(),
      ),
    );

    expect(find.text('贺州学院'), findsOneWidget);
    expect(
      find.text('当前 HAR 的登录票据会跳转到 HTTP 教务系统；完成学校 HTTPS 登录确认后，才能接入个人课表。'),
      findsOneWidget,
    );
    await tester.tap(find.text('先看看演示课表'));
    await tester.pump();
    await tester.tap(find.text('进入课表演示'));
    await tester.pumpAndSettle();
    expect(find.text('第 12 周'), findsOneWidget);
    expect(find.text('数据结构'), findsAtLeastNWidgets(1));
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
    'API requires HTTPS and posts the captured timetable request fields',
    () async {
      expect(
        () => HzuTimetableApi(baseUri: Uri.parse('http://jwglxt.hzxy.edu.cn')),
        throwsArgumentError,
      );

      final client = MockClient((request) async {
        expect(request.url.scheme, 'https');
        expect(request.url.host, 'jwglxt.hzxy.edu.cn');
        expect(request.url.path, '/jwglxt/kbcx/xskbcx_cxXsgrkb.html');
        expect(request.url.queryParameters['gnmkdm'], 'N2151');
        expect(request.method, 'POST');
        expect(request.headers['cookie'], 'NATIVE_SESSION=test-session');
        expect(request.bodyFields['xnm'], '2026');
        expect(request.bodyFields['xqm'], '3');
        expect(request.bodyFields['kzlx'], 'ck');
        return http.Response(
          jsonEncode({
            'kbList': [
              {'kcmc': '课表 API 测试课', 'xqj': 1, 'jc': '1-2'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final api = HzuTimetableApi(
        baseUri: Uri.parse('https://jwglxt.hzxy.edu.cn'),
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

  test('session rejects raw CAS and web tickets', () {
    final session = TimetableSession(
      serviceFactory: HzuServiceFactory(),
      timetableApi: HzuTimetableApi(
        baseUri: Uri.parse('https://jwglxt.hzxy.edu.cn'),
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
  }) async {}
}

class _TestDemoRepository implements TimetableRepository {
  const _TestDemoRepository();

  @override
  DateTime get referenceDate => DateTime(2026, 11, 18);

  @override
  String get termLabel => '演示学期';

  @override
  int get referenceWeek => 12;

  @override
  int get weekCount => 18;

  @override
  Future<TimetableWeek> fetchWeek(int week) =>
      const DemoTimetableRepository().fetchWeek(week);
}
