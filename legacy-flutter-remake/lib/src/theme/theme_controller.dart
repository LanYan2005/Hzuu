import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../ui/theme/campus_theme.dart';

/// 预设主题色（偏深、饱和，避免发粉发灰）。
class ThemePreset {
  const ThemePreset({required this.id, required this.name, required this.seed});

  final String id;
  final String name;
  final Color seed;
}

const themePresets = <ThemePreset>[
  ThemePreset(id: 'crimson', name: '学院红', seed: Color(0xFF8B1A1F)),
  ThemePreset(id: 'wine', name: '酒红', seed: Color(0xFF6B1E2A)),
  ThemePreset(id: 'amber', name: '琥珀', seed: Color(0xFFB45309)),
  ThemePreset(id: 'forest', name: '松绿', seed: Color(0xFF1B5E3B)),
  ThemePreset(id: 'teal', name: '青玉', seed: Color(0xFF0F6B6B)),
  ThemePreset(id: 'navy', name: '藏青', seed: Color(0xFF1E3A5F)),
  ThemePreset(id: 'indigo', name: '靛蓝', seed: Color(0xFF3730A3)),
  ThemePreset(id: 'slate', name: '青灰', seed: Color(0xFF3F4A5A)),
];

const defaultThemeSeed = Color(0xFF8B1A1F);

class ThemeController extends ChangeNotifier {
  ThemeController({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _seedKey = 'campus_theme_seed';

  final FlutterSecureStorage _storage;
  Color _seed = defaultThemeSeed;
  bool _ready = false;

  Color get seed => _seed;
  bool get ready => _ready;

  Future<void> load() async {
    final raw = await _storage.read(key: _seedKey);
    if (raw != null && raw.isNotEmpty) {
      final parsed = _parseHex(raw);
      if (parsed != null) _seed = parsed;
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> setSeed(Color color) async {
    _seed = Color(color.toARGB32() | 0xFF000000);
    await _storage.write(key: _seedKey, value: _toHex(_seed));
    notifyListeners();
  }

  CampusPalette palette(Brightness brightness) =>
      CampusTheme.buildPalette(_seed, brightness);

  ThemeData lightTheme() => CampusTheme.light(seed: _seed);

  ThemeData darkTheme() => CampusTheme.dark(seed: _seed);

  static String _toHex(Color c) {
    final v = c.toARGB32() & 0xFFFFFF;
    return v.toRadixString(16).padLeft(6, '0').toUpperCase();
  }

  static Color? _parseHex(String raw) {
    var s = raw.trim();
    if (s.startsWith('#')) s = s.substring(1);
    if (s.length == 6) {
      final v = int.tryParse(s, radix: 16);
      if (v == null) return null;
      return Color(0xFF000000 | v);
    }
    if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      if (v == null) return null;
      return Color(v);
    }
    return null;
  }
}

class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope not found');
    return scope!.notifier!;
  }

  static ThemeController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ThemeScope>()?.notifier;
  }
}
