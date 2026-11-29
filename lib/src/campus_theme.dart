import 'package:flutter/material.dart';

abstract final class CampusColor {
  static const paper = Color(0xFFF5F5EE);
  static const panel = Color(0xFFFFFEFA);
  static const ink = Color(0xFF192E25);
  static const muted = Color(0xFF4F6359);
  static const pine = Color(0xFF174736);
  static const line = Color(0xFFDAE2D8);
  static const moss = Color(0xFFE1EBDF);
  static const sun = Color(0xFFFFDE9A);
  static const clay = Color(0xFFF5E7D9);
}

final campusTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: CampusColor.pine).copyWith(
    primary: CampusColor.pine,
    onPrimary: CampusColor.panel,
    surface: CampusColor.panel,
    onSurface: CampusColor.ink,
    outline: CampusColor.line,
  ),
  scaffoldBackgroundColor: CampusColor.paper,
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: CampusColor.panel,
    hintStyle: const TextStyle(color: CampusColor.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderSide: const BorderSide(color: CampusColor.line),
      borderRadius: BorderRadius.circular(13),
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: CampusColor.line),
      borderRadius: BorderRadius.circular(13),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  ),
);

class DemoPill extends StatelessWidget {
  const DemoPill({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: CampusColor.sun,
      borderRadius: BorderRadius.circular(20),
    ),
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
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: light ? CampusColor.sun : CampusColor.pine,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(
      Icons.view_week_outlined,
      color: light ? CampusColor.pine : CampusColor.panel,
      size: 24,
    ),
  );
}
