import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme_controller.dart';
import 'theme/campus_theme.dart';

Future<void> showThemePickerSheet(BuildContext context) {
  final seed = ThemeScope.of(context).seed;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: CampusTheme.of(context).surfaceLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _ThemePickerBody(initialSeed: seed),
  );
}

class _ThemePickerBody extends StatefulWidget {
  const _ThemePickerBody({required this.initialSeed});

  final Color initialSeed;

  @override
  State<_ThemePickerBody> createState() => _ThemePickerBodyState();
}

class _ThemePickerBodyState extends State<_ThemePickerBody> {
  late double _hue;
  late double _sat;
  late double _light;
  final _hex = TextEditingController();

  @override
  void initState() {
    super.initState();
    final hsl = HSLColor.fromColor(widget.initialSeed);
    _hue = hsl.hue;
    _sat = hsl.saturation.clamp(0.35, 0.9);
    _light = hsl.lightness.clamp(0.2, 0.45);
    _hex.text = _hexOf(widget.initialSeed);
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  Color get _custom => HSLColor.fromAHSL(1, _hue, _sat, _light).toColor();

  String _hexOf(Color c) =>
      (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  Future<void> _apply(Color color) async {
    await ThemeScope.of(context).setSeed(color);
    if (!mounted) return;
    setState(() {
      final hsl = HSLColor.fromColor(color);
      _hue = hsl.hue;
      _sat = hsl.saturation.clamp(0.35, 0.9);
      _light = hsl.lightness.clamp(0.2, 0.45);
      _hex.text = _hexOf(color);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final current = ThemeScope.of(context).seed;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: c.outline.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '主题色',
            style: TextStyle(
              color: c.ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '选择预设或自定义颜色，立即应用到全站按钮与强调色。',
            style: TextStyle(color: c.muted, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final p in themePresets)
                _PresetChip(
                  preset: p,
                  selected: (current.toARGB32() & 0xFFFFFF) ==
                      (p.seed.toARGB32() & 0xFFFFFF),
                  onTap: () => _apply(p.seed),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '自定义',
            style: TextStyle(
              color: c.ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _custom,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.outlineVariant),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _hex,
                  style: TextStyle(color: c.ink, fontSize: 14),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9a-fA-F]')),
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(
                    prefixText: '#',
                    hintText: '8B1A1F',
                    isDense: true,
                    filled: true,
                    fillColor: c.surfaceLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.outlineVariant),
                    ),
                  ),
                  onSubmitted: (v) {
                    final parsed = int.tryParse(v, radix: 16);
                    if (parsed == null) return;
                    _apply(Color(0xFF000000 | parsed));
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => _apply(_custom),
                style: FilledButton.styleFrom(
                  backgroundColor: c.primary,
                  foregroundColor: c.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  minimumSize: const Size(72, 44),
                ),
                child: const Text('应用'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _slider(c, '色相', _hue, 0, 360, (v) => setState(() => _hue = v)),
          _slider(c, '饱和', _sat, 0.35, 0.9, (v) => setState(() => _sat = v)),
          _slider(c, '明度', _light, 0.18, 0.48, (v) => setState(() => _light = v)),
        ],
      ),
    );
  }

  Widget _slider(
    CampusPalette c,
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 36,
          child: Text(label, style: TextStyle(color: c.muted, fontSize: 12)),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: c.primary,
              thumbColor: c.primary,
              inactiveTrackColor: c.outlineVariant,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final ThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 76,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(
          color: c.surfaceLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? c.primary : c.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: preset.seed,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              preset.name,
              style: TextStyle(
                color: c.ink,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
