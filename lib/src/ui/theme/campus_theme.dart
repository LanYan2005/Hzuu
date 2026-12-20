import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/theme_controller.dart';

/// 校园调色板；可由主题色种子动态生成。
class CampusPalette {
  const CampusPalette({
    required this.isDark,
    required this.primary,
    required this.onPrimary,
    required this.primaryFill,
    required this.onPrimaryFill,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.surfaceLowest,
    required this.surfaceLow,
    required this.surfaceContainer,
    required this.surfaceHigh,
    required this.surfaceVariant,
    required this.ink,
    required this.muted,
    required this.outline,
    required this.outlineVariant,
    required this.danger,
    required this.badgeBg,
    required this.badgeFg,
    required this.tileEmerald,
    required this.onTileEmerald,
    required this.tileAmber,
    required this.onTileAmber,
    required this.tileRose,
    required this.onTileRose,
    required this.tileSage,
    required this.onTileSage,
    required this.tileStone,
    required this.onTileStone,
  });

  final bool isDark;
  final Color primary;
  final Color onPrimary;
  final Color primaryFill;
  final Color onPrimaryFill;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color surfaceLowest;
  final Color surfaceLow;
  final Color surfaceContainer;
  final Color surfaceHigh;
  final Color surfaceVariant;
  final Color ink;
  final Color muted;
  final Color outline;
  final Color outlineVariant;
  final Color danger;
  final Color badgeBg;
  final Color badgeFg;
  final Color tileEmerald;
  final Color onTileEmerald;
  final Color tileAmber;
  final Color onTileAmber;
  final Color tileRose;
  final Color onTileRose;
  final Color tileSage;
  final Color onTileSage;
  final Color tileStone;
  final Color onTileStone;
}

abstract final class CampusTheme {
  static const brand = Color(0xFF8B1A1F);
  static const brandFill = Color(0xFF9B2C31);
  static const background = Color(0xFFFAF9F5);
  static const ink = Color(0xFF1B1C1A);
  static const muted = Color(0xFF5B403D);

  /// 由主题色衍生一组仍可区分、但整体跟色的服务卡配色。
  static (Color bg, Color fg) _themeTile(
    Color seed, {
    required double hueShift,
    required bool dark,
    double lightSat = 0.28,
    double lightLight = 0.93,
    double darkSat = 0.32,
    double darkLight = 0.16,
    double inkLight = 0.24,
    double inkDarkLight = 0.82,
  }) {
    final base = HSLColor.fromColor(seed);
    final hue = (base.hue + hueShift) % 360;
    if (!dark) {
      final bg = HSLColor.fromAHSL(
        1,
        hue,
        lightSat.clamp(0.12, 0.45),
        lightLight.clamp(0.88, 0.96),
      ).toColor();
      final fg = HSLColor.fromAHSL(
        1,
        hue,
        base.saturation.clamp(0.4, 0.75),
        inkLight.clamp(0.18, 0.32),
      ).toColor();
      return (bg, fg);
    }
    final bg = HSLColor.fromAHSL(
      1,
      hue,
      darkSat.clamp(0.18, 0.5),
      darkLight.clamp(0.12, 0.22),
    ).toColor();
    final fg = HSLColor.fromAHSL(
      1,
      hue,
      base.saturation.clamp(0.3, 0.65),
      inkDarkLight.clamp(0.72, 0.88),
    ).toColor();
    return (bg, fg);
  }

  /// 按主题种子 + 亮度生成完整调色板。
  static CampusPalette buildPalette(Color seed, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final hsl = HSLColor.fromColor(seed);

    // 压低过浅的种子，保证按钮/描边够实。
    final deep = hsl
        .withSaturation(hsl.saturation.clamp(0.45, 0.85))
        .withLightness(hsl.lightness.clamp(0.22, 0.42))
        .toColor();
    final fill = HSLColor.fromColor(deep)
        .withLightness(
          (HSLColor.fromColor(deep).lightness + 0.06).clamp(0.0, 0.5),
        )
        .toColor();
    final container = HSLColor.fromColor(deep)
        .withLightness(
          (HSLColor.fromColor(deep).lightness + 0.14).clamp(0.0, 0.58),
        )
        .toColor();

    // 色相只做小幅偏移（±45 内），否则空教室/通知会锁死在绿色，换主题几乎看不出变化。
    final rose = _themeTile(deep, hueShift: 0, dark: dark, lightSat: 0.34);
    final amber = _themeTile(
      deep,
      hueShift: 22,
      dark: dark,
      lightSat: 0.30,
      lightLight: 0.92,
    );
    final sage = _themeTile(
      deep,
      hueShift: -32,
      dark: dark,
      lightSat: 0.36,
      lightLight: 0.90,
    );
    final emerald = _themeTile(
      deep,
      hueShift: 42,
      dark: dark,
      lightSat: 0.34,
      lightLight: 0.90,
    );
    final stone = _themeTile(
      deep,
      hueShift: -12,
      dark: dark,
      lightSat: 0.16,
      lightLight: 0.94,
      darkSat: 0.16,
    );

    if (!dark) {
      final soft = Color.lerp(deep, const Color(0xFFFAF9F5), 0.88)!;
      final outlineSoft = Color.lerp(deep, const Color(0xFFE8E4E0), 0.55)!;
      return CampusPalette(
        isDark: false,
        primary: deep,
        onPrimary: Colors.white,
        primaryFill: fill,
        onPrimaryFill: Colors.white,
        primaryContainer: container,
        onPrimaryContainer: Color.lerp(deep, Colors.white, 0.82)!,
        secondary: const Color(0xFF9B4500),
        background: const Color(0xFFFAF9F5),
        surface: const Color(0xFFFAF9F5),
        surfaceLowest: const Color(0xFFFFFFFF),
        surfaceLow: const Color(0xFFF4F4F0),
        surfaceContainer: const Color(0xFFEFEEEA),
        surfaceHigh: const Color(0xFFE9E8E4),
        surfaceVariant: soft,
        ink: const Color(0xFF1B1C1A),
        muted: Color.lerp(deep, const Color(0xFF4A3A38), 0.35)!,
        outline: Color.lerp(deep, const Color(0xFF6B5A58), 0.4)!,
        outlineVariant: outlineSoft,
        danger: const Color(0xFFBA1A1A),
        badgeBg: Color.lerp(deep, Colors.white, 0.88)!,
        badgeFg: deep,
        tileEmerald: emerald.$1,
        onTileEmerald: emerald.$2,
        tileAmber: amber.$1,
        onTileAmber: amber.$2,
        tileRose: rose.$1,
        onTileRose: rose.$2,
        tileSage: sage.$1,
        onTileSage: sage.$2,
        tileStone: stone.$1,
        onTileStone: stone.$2,
      );
    }

    final lightPrimary = HSLColor.fromColor(deep)
        .withLightness(0.78)
        .withSaturation(hsl.saturation.clamp(0.35, 0.7))
        .toColor();
    return CampusPalette(
      isDark: true,
      primary: lightPrimary,
      onPrimary: HSLColor.fromColor(deep).withLightness(0.18).toColor(),
      primaryFill: fill,
      onPrimaryFill: Colors.white,
      primaryContainer: HSLColor.fromColor(deep).withLightness(0.28).toColor(),
      onPrimaryContainer: Color.lerp(lightPrimary, Colors.white, 0.35)!,
      secondary: const Color(0xFFFFB68E),
      background: const Color(0xFF121412),
      surface: const Color(0xFF121412),
      surfaceLowest: const Color(0xFF0D0F0D),
      surfaceLow: const Color(0xFF1B1C1A),
      surfaceContainer: const Color(0xFF1F201E),
      surfaceHigh: const Color(0xFF292A28),
      surfaceVariant: HSLColor.fromColor(deep).withLightness(0.28).toColor(),
      ink: const Color(0xFFE3E2DF),
      muted: Color.lerp(lightPrimary, const Color(0xFFE4BEB9), 0.4)!,
      outline: Color.lerp(lightPrimary, const Color(0xFFAB8985), 0.35)!,
      outlineVariant: HSLColor.fromColor(deep).withLightness(0.28).toColor(),
      danger: const Color(0xFFFFB4AB),
      badgeBg: HSLColor.fromColor(deep).withLightness(0.16).toColor(),
      badgeFg: lightPrimary,
      tileEmerald: emerald.$1,
      onTileEmerald: emerald.$2,
      tileAmber: amber.$1,
      onTileAmber: amber.$2,
      tileRose: rose.$1,
      onTileRose: rose.$2,
      tileSage: sage.$1,
      onTileSage: sage.$2,
      tileStone: stone.$1,
      onTileStone: stone.$2,
    );
  }

  /// 读取当前主题种子对应的调色板。
  static CampusPalette of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final seed = ThemeScope.maybeOf(context)?.seed ?? defaultThemeSeed;
    return buildPalette(seed, brightness);
  }

  /// 无 context 时按系统亮度 + 默认种子。
  static CampusPalette get palette {
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return buildPalette(defaultThemeSeed, brightness);
  }

  /// 状态栏 / 导航栏与页面背景同色，避免登录页顶栏发白或发黑。
  static SystemUiOverlayStyle overlayFor(CampusPalette c) {
    final lightIcons = c.isDark;
    return SystemUiOverlayStyle(
      statusBarColor: c.background,
      statusBarIconBrightness:
          lightIcons ? Brightness.light : Brightness.dark,
      statusBarBrightness: lightIcons ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: c.background,
      systemNavigationBarIconBrightness:
          lightIcons ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    );
  }

  static ThemeData _build(CampusPalette c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.secondary,
      onSecondary: brightness == Brightness.dark ? c.ink : Colors.white,
      error: c.danger,
      onError: brightness == Brightness.dark ? c.ink : Colors.white,
      surface: c.surface,
      onSurface: c.ink,
    );
    final overlay = overlayFor(c);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      appBarTheme: AppBarTheme(
        backgroundColor: c.surfaceLowest,
        foregroundColor: c.ink,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlay,
        titleTextStyle: TextStyle(
          color: c.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primaryFill,
          foregroundColor: c.onPrimaryFill,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          minimumSize: const Size.fromHeight(52),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.primary;
          return null;
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceLow,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.outlineVariant),
        ),
      ),
    );
  }

  static ThemeData light({Color? seed}) =>
      _build(buildPalette(seed ?? defaultThemeSeed, Brightness.light), Brightness.light);

  static ThemeData dark({Color? seed}) =>
      _build(buildPalette(seed ?? defaultThemeSeed, Brightness.dark), Brightness.dark);
}

/// 课程稳定色：同课同色（课程名哈希）。
abstract final class CoursePalette {
  static const tilesLight = <(Color, Color)>[
    (Color(0xFFDDF4E8), Color(0xFF003823)),
    (Color(0xFFFFEDE5), Color(0xFF532200)),
    (Color(0xFFFFEDEB), Color(0xFF591B1D)),
    (Color(0xFFE9F4EA), Color(0xFF29332C)),
    (Color(0xFFEFEEEA), Color(0xFF2F312E)),
    (Color(0xFFE3EEF8), Color(0xFF1A3348)),
    (Color(0xFFF0E8F6), Color(0xFF3A2448)),
    (Color(0xFFFFF0D9), Color(0xFF4A3200)),
  ];

  static const tilesDark = <(Color, Color)>[
    (Color(0xFF152E24), Color(0xFFA8E5C7)),
    (Color(0xFF342117), Color(0xFFFFD3B8)),
    (Color(0xFF361D20), Color(0xFFFFC9CD)),
    (Color(0xFF1E2B22), Color(0xFFC3DEC9)),
    (Color(0xFF252624), Color(0xFFD8D9D5)),
    (Color(0xFF1A2E40), Color(0xFFA8C8E8)),
    (Color(0xFF322040), Color(0xFFD4B8E8)),
    (Color(0xFF3A2C10), Color(0xFFFFD89A)),
  ];

  static (Color, Color) tileOf(String name, {bool dark = false}) {
    var h = 0;
    for (final c in name.codeUnits) {
      h = 0x1fffffff & (h + c);
      h = 0x1fffffff & (h + ((0x0007ffff & h) << 10));
      h ^= h >> 6;
    }
    h = 0x1fffffff & (h + ((0x03ffffff & h) << 3));
    h ^= h >> 11;
    h = 0x1fffffff & (h + ((0x00003fff & h) << 15));
    final tiles = dark ? tilesDark : tilesLight;
    return tiles[h.abs() % tiles.length];
  }
}

/// 左侧节次轴开课时间；第 11 节约 20:45–21:20。
abstract final class PeriodAxis {
  static const starts = <String>[
    '08:00', '08:50', '10:00', '10:50',
    '14:00', '14:50', '15:55', '16:45',
    '19:00', '19:50', '20:45',
  ];

  static const ends = <String>[
    '08:45', '09:35', '10:45', '11:35',
    '14:45', '15:35', '16:40', '17:30',
    '19:45', '20:35', '21:20',
  ];
}
