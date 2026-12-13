// finesse · register=product · design-language=apple · apple-mode=app
// 贺州学院校园工具 · 品牌绿 + 课程稳定色板 · Cupertino 视觉层
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 系统语义色：跟随浅色/深色/高对比外观。
abstract final class CampusColors {
  static const background = CupertinoColors.systemGroupedBackground;
  static const surface = CupertinoColors.secondarySystemGroupedBackground;
  static const secondarySurface = CupertinoColors.tertiarySystemFill;
  static const ink = CupertinoColors.label;
  static const muted = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF5F6069),
    darkColor: Color(0xFFB8B8C2),
  );
  static const line = CupertinoColors.separator;

  /// 品牌色：贺州学院校园常青绿（替换默认 iOS 蓝）。
  static const brand = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF1E6B4A),
    darkColor: Color(0xFF6BC79A),
  );
  static const brandFill = Color(0xFF1E6B4A);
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

/// 课程稳定色板：同一门课在任何页面、任何周次颜色一致。
/// 用课程名哈希取色 —— 颜色编码“这是哪门课”，不是装饰。
class CoursePalette {
  static const _light = <Color>[
    Color(0xFF9C4A38), // 赭红
    Color(0xFF8A6A2B), // 金桂
    Color(0xFF3E6C9E), // 靛蓝
    Color(0xFF6C5A9E), // 藤紫
    Color(0xFF256E52), // 松绿
    Color(0xFF2A7F86), // 青碧
    Color(0xFFA2542E), // 赭橙
    Color(0xFF9E4A68), // 玫褐
  ];
  static const _dark = <Color>[
    Color(0xFFE39182),
    Color(0xFFD9BC72),
    Color(0xFF93B9E2),
    Color(0xFFB7A5DC),
    Color(0xFF83CBA8),
    Color(0xFF86CFD4),
    Color(0xFFE5A87D),
    Color(0xFFE5A0B8),
  ];

  /// 周课表格子：浅底 + 深字，与青桐稿一致。
  static const _tiles = <(Color, Color)>[
    (Color(0xFFDDF4E8), Color(0xFF003823)), // emerald
    (Color(0xFFFFEDE5), Color(0xFF532200)), // amber
    (Color(0xFFFFEDEB), Color(0xFF591B1D)), // rose
    (Color(0xFFE9F4EA), Color(0xFF29332C)), // sage
    (Color(0xFFEFEEEA), Color(0xFF2F312E)), // stone
    (Color(0xFFE3EEF8), Color(0xFF1A3348)), // sky
    (Color(0xFFF0E8F6), Color(0xFF3A2448)), // lilac
    (Color(0xFFFFF0D9), Color(0xFF4A3200)), // sand
  ];
  static const _tilesDark = <(Color, Color)>[
    (Color(0xFF1A3D2E), Color(0xFF98E9BC)),
    (Color(0xFF4A2A14), Color(0xFFFFB68D)),
    (Color(0xFF4A1E20), Color(0xFFFFB3B1)),
    (Color(0xFF243028), Color(0xFFC5E0C8)),
    (Color(0xFF2A2B28), Color(0xFFE3E2DF)),
    (Color(0xFF1A2E40), Color(0xFFA8C8E8)),
    (Color(0xFF322040), Color(0xFFD4B8E8)),
    (Color(0xFF3A2C10), Color(0xFFFFD89A)),
  ];

  static int indexOf(String name) {
    var hash = 0;
    for (final unit in name.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    return hash % _light.length;
  }

  /// 课程名 → 稳定索引。同一门课永远同色。
  static Color of(BuildContext context, String name) {
    final index = indexOf(name);
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return (dark ? _dark : _light)[index];
  }

  /// 网格课块：背景色与前景字色成对返回。
  static (Color bg, Color fg) tileOf(BuildContext context, String name) {
    final index = indexOf(name) % _tiles.length;
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return (dark ? _tilesDark : _tiles)[index];
  }
}

ThemeData campusAppTheme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(
    seedColor: CampusColors.brandFill,
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: colors,
    splashFactory: NoSplash.splashFactory,
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: CampusColors.brand,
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

/// 基础卡面：细发丝描边 + 16 圆角，替代旧无边纯白卡。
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
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: CampusColors.resolve(
          context,
          CampusColors.muted,
        ).withValues(alpha: .14),
        width: 0.5,
      ),
    ),
    child: child,
  );
}

/// 页首大标题。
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
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.22,
        letterSpacing: -.5,
      ),
    ),
  );
}

/// 课程色条：课程卡左侧的 4px 竖条，颜色取自 [CoursePalette]。
class CourseColorBar extends StatelessWidget {
  const CourseColorBar({super.key, required this.color, this.height = 44});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: 4,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

/// 学院印记：官方校徽（爬自学校官网），登录页与首页的品牌锚点。
class CampusMark extends StatelessWidget {
  const CampusMark({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Image.asset(
      'assets/school_badge.png',
      fit: BoxFit.contain,
      errorBuilder: (context, error, stack) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: CampusColors.resolve(context, CampusColors.brand),
          borderRadius: BorderRadius.circular(size * .26),
        ),
        child: Center(
          child: Text(
            '贺',
            style: TextStyle(
              color: CupertinoColors.white,
              fontSize: size * .42,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ),
  );
}
