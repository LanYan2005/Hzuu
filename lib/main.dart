import 'package:flutter/material.dart';

import 'src/auth_service.dart';
import 'src/campus_theme.dart';
import 'src/hzu_service_factory.dart';
import 'src/login_page.dart';
import 'src/timetable_data.dart';
import 'src/timetable_api.dart';
import 'src/timetable_page.dart';
import 'src/timetable_session.dart';

void main() => runApp(HzuApp());

class HzuApp extends StatefulWidget {
  HzuApp({
    super.key,
    HzuServiceFactory? serviceFactory,
    HzuTimetableApi? timetableApi,
    CampusAuthService? authService,
    this.demoRepository,
  }) : serviceFactory =
           serviceFactory ?? HzuServiceFactory(timetableApi: timetableApi),
       _authServiceOverride = authService;

  final HzuServiceFactory serviceFactory;
  final CampusAuthService? _authServiceOverride;
  final TimetableRepository? demoRepository;

  @override
  State<HzuApp> createState() => _HzuAppState();
}

class _HzuAppState extends State<HzuApp> {
  late final TimetableSession _session;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    _session = TimetableSession(serviceFactory: widget.serviceFactory);
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '贺院课表',
    debugShowCheckedModeBanner: false,
    theme: campusTheme,
    home: _signedIn
        ? TimetablePage(
            repository:
                widget.demoRepository ?? const DemoTimetableRepository(),
            onSignOut: () => setState(() {
              _session.clear();
              _signedIn = false;
            }),
          )
        : LoginPage(
            authService: widget._authServiceOverride ?? _session.authService,
            onSignIn: () => setState(() => _signedIn = true),
          ),
  );
}
