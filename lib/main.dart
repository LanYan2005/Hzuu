import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/session/timetable_session.dart';
import 'src/theme/theme_controller.dart';
import 'src/ui/home_placeholder.dart';
import 'src/ui/login_page.dart';
import 'src/ui/theme/campus_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HzuApp());
}

class HzuApp extends StatefulWidget {
  const HzuApp({super.key});

  @override
  State<HzuApp> createState() => _HzuAppState();
}

class _HzuAppState extends State<HzuApp> {
  late final TimetableSession _session = TimetableSession();
  late final ThemeController _theme = ThemeController();
  bool _booting = true;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await Future.wait([
      _theme.load(),
      _session.restoreSession().then((ok) {
        _signedIn = ok;
      }),
    ]);
    if (!mounted) return;
    setState(() => _booting = false);
  }

  @override
  void dispose() {
    _session.dispose();
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _theme,
      child: ListenableBuilder(
        listenable: _theme,
        builder: (context, _) {
          return MaterialApp(
            title: '贺州学院',
            debugShowCheckedModeBanner: false,
            theme: _theme.lightTheme(),
            darkTheme: _theme.darkTheme(),
            themeMode: ThemeMode.system,
            builder: (context, child) {
              // 状态栏 / 导航栏与当前主题背景同色（登录页奶油纸色，不再发白）。
              final c = CampusTheme.of(context);
              final overlay = CampusTheme.overlayFor(c);
              SystemChrome.setSystemUIOverlayStyle(overlay);
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlay,
                child: ColoredBox(
                  color: c.background,
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: _booting
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : _signedIn
                    ? HomePlaceholder(
                        session: _session,
                        onSignOut: () async {
                          await _session.signOut();
                          if (!mounted) return;
                          setState(() => _signedIn = false);
                        },
                      )
                    : LoginPage(
                        session: _session,
                        onSignedIn: () => setState(() => _signedIn = true),
                      ),
          );
        },
      ),
    );
  }
}
