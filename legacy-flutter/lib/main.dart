import 'package:flutter/material.dart';

import 'src/auth_service.dart';
import 'src/campus_home.dart';
import 'src/campus_theme.dart';
import 'src/hzu_service_factory.dart';
import 'src/login_page.dart';
import 'src/timetable_page.dart';
import 'src/timetable_api.dart';
import 'src/timetable_session.dart';
void main() => runApp(HzuApp());

class HzuApp extends StatefulWidget {
  HzuApp({
    super.key,
    HzuServiceFactory? serviceFactory,
    HzuTimetableApi? timetableApi,
    CampusAuthService? authService,
  }) : serviceFactory =
           serviceFactory ?? HzuServiceFactory(timetableApi: timetableApi),
       _authServiceOverride = authService;

  final HzuServiceFactory serviceFactory;
  final CampusAuthService? _authServiceOverride;

  @override
  State<HzuApp> createState() => _HzuAppState();
}

class _HzuAppState extends State<HzuApp> {
  late final TimetableSession _session;
  bool _signedIn = false;
  bool _showTimetable = false;

  @override
  void initState() {
    super.initState();
    _session = TimetableSession(
      serviceFactory: widget.serviceFactory,
      authService: widget._authServiceOverride,
    );
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final restored = await _session.restoreSession();
      debugPrint('session restore: $restored');
      if (mounted && restored) setState(() => _signedIn = true);
    } catch (error) {
      debugPrint('session restore error: $error');
      // A network failure leaves the saved session intact; login remains available.
    }
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  void _signOut() => setState(() {
    _session.clear();
    _signedIn = false;
    _showTimetable = false;
  });

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '贺州学院',
    debugShowCheckedModeBanner: false,
    theme: campusAppTheme(MediaQuery.platformBrightnessOf(context)),
    home: _signedIn
        ? (_showTimetable
              ? TimetablePage(
                  repository: _session,
                  onSignOut: _signOut,
                  onBack: () => setState(() => _showTimetable = false),
                )
              : CampusHome(
                  session: _session,
                  onOpenTimetable: () => setState(() => _showTimetable = true),
                  onSignOut: _signOut,
                ))
        : LoginPage(
            authService: widget._authServiceOverride ?? _session.authService,
            accountSignIn: _session.signIn,
            onSignIn: () => setState(() {
              _signedIn = true;
              _showTimetable = false;
            }),
          ),
  );
}
