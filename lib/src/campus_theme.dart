// finesse · register=product · design-language=apple · apple-mode=app
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

abstract final class CampusColors {
  static const background = CupertinoColors.systemGroupedBackground;
  static const surface = CupertinoColors.secondarySystemGroupedBackground;
  static const secondarySurface = CupertinoColors.tertiarySystemFill;
  static const ink = CupertinoColors.label;
  static const muted = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF5F6069),
    darkColor: Color(0xFFB8B8C2),
  );
  static const blue = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF005BC4),
    darkColor: Color(0xFF75B8FF),
  );
  static const actionFill = Color(0xFF005BC4);
  static const line = CupertinoColors.separator;
  static const green = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF21784A),
    darkColor: Color(0xFF76DAA4),
  );
  static const red = CupertinoColors.destructiveRed;

  static Color resolve(BuildContext context, Color color) =>
      CupertinoDynamicColor.resolve(color, context);

  static Color bar(BuildContext context) => resolve(
    context,
    surface,
  ).withValues(alpha: MediaQuery.highContrastOf(context) ? 1 : .92);
}

ThemeData campusAppTheme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(
    seedColor: CampusColors.actionFill,
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: colors,
    splashFactory: NoSplash.splashFactory,
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: CampusColors.blue,
      primaryContrastingColor: CupertinoColors.white,
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 15, height: 1.4, letterSpacing: 0),
    ),
  );
}

class CampusContent extends StatelessWidget {
  const CampusContent({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

class CampusCard extends StatelessWidget {
  const CampusCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    padding: padding,
    decoration: BoxDecoration(
      color: CampusColors.resolve(context, CampusColors.surface),
      borderRadius: BorderRadius.circular(20),
      border: MediaQuery.highContrastOf(context)
          ? Border.all(color: CampusColors.resolve(context, CampusColors.muted))
          : null,
    ),
    child: child,
  );
}

class CampusHeading extends StatelessWidget {
  const CampusHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: TextStyle(
        color: CampusColors.resolve(context, CampusColors.ink),
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.22,
      ),
    ),
  );
}

abstract final class CampusColor {
  static const paper = Color(0xFFEAF1EE);
  static const panel = Color(0xCCFFFFFF);
  static const ink = Color(0xFF132B27);
  static const muted = Color(0xFF607873);
  static const pine = Color(0xFF176B59);
  static const line = Color(0x88FFFFFF);
  static const moss = Color(0xFFD9E9E1);
  static const sun = Color(0xFFFFD88A);
  static const clay = Color(0xFFF6DDD1);
  static const glass = Color(0xBFFFFFFF);
}

BoxDecoration glassDecoration({double radius = 24, Color? tint}) =>
    BoxDecoration(
      color: tint ?? CampusColor.glass,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.white.withValues(alpha: .82),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: CampusColor.ink.withValues(alpha: .08),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
        BoxShadow(
          color: Colors.white.withValues(alpha: .65),
          blurRadius: 2,
          offset: const Offset(-1, -1),
        ),
      ],
    );

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 26,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(
        padding: padding,
        decoration: glassDecoration(radius: radius),
        child: child,
      ),
    ),
  );
}

final campusTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: CampusColor.pine).copyWith(
    primary: CampusColor.pine,
    onPrimary: Colors.white,
    surface: CampusColor.paper,
    onSurface: CampusColor.ink,
    outline: CampusColor.line,
  ),
  scaffoldBackgroundColor: CampusColor.paper,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: .66),
    hintStyle: const TextStyle(color: CampusColor.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: OutlineInputBorder(
      borderSide: BorderSide(color: Colors.white.withValues(alpha: .9)),
      borderRadius: BorderRadius.circular(17),
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: Colors.white.withValues(alpha: .9)),
      borderRadius: BorderRadius.circular(17),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: CampusColor.pine, width: 1.5),
      borderRadius: BorderRadius.circular(17),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  ),
);

class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFF5F7F2),
                CampusColor.paper,
                const Color(0xFFDCEBE5),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        top: -90,
        right: -70,
        child: _orb(250, const Color(0x553CA58A)),
      ),
      Positioned(
        top: 300,
        left: -115,
        child: _orb(230, const Color(0x55EACD91)),
      ),
      Positioned(
        bottom: -120,
        right: -60,
        child: _orb(280, const Color(0x443DA9A0)),
      ),
      Positioned.fill(child: child),
    ],
  );
  Widget _orb(double size, Color color) => ImageFiltered(
    imageFilter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

class DemoPill extends StatelessWidget {
  const DemoPill({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: glassDecoration(radius: 30),
    child: const Text(
      '本地演示',
      style: TextStyle(
        color: CampusColor.ink,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class CampusMark extends StatelessWidget {
  const CampusMark({super.key, this.light = false});
  final bool light;
  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 46,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: light
            ? [CampusColor.sun, const Color(0xFFFFE9B8)]
            : [CampusColor.pine, const Color(0xFF38A58A)],
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: CampusColor.pine.withValues(alpha: .2),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Icon(
      Icons.view_week_outlined,
      color: light ? CampusColor.pine : Colors.white,
      size: 24,
    ),
  );
}
