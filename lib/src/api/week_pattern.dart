/// 解析正方教务 `zcd` 周次描述。
///
/// 例：`1-16周`、`1-12周,14-16周`、`1-16周(单)`、`2-16周(双)`、
/// `1-5,7-11周(单)`、`2-4周(双),5-18周`。
class WeekPattern {
  const WeekPattern._();

  static Set<int> weeksOf(String? zcd) {
    final raw = zcd?.trim() ?? '';
    if (raw.isEmpty) return const {};

    // 去掉「(13-13节)」这类节次说明，避免把节次数字误当成周次。
    final cleaned = raw
        .replaceAll(RegExp(r'\([^)]*节[^)]*\)'), '')
        .replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) return const {};

    final parts =
        cleaned.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty);
    if (parts.isEmpty) return const {};

    final groups = <String>[];
    final buf = <String>[];
    for (final part in parts) {
      buf.add(part);
      if (part.contains('周')) {
        groups.add(buf.join(','));
        buf.clear();
      }
    }
    if (buf.isNotEmpty) {
      groups.add(buf.join(','));
    }

    final weeks = <int>{};
    for (final group in groups) {
      weeks.addAll(_weeksInGroup(group));
    }
    return weeks;
  }

  static bool includes(String? zcd, int week) {
    if (week < 1) return false;
    final weeks = weeksOf(zcd);
    // 无周次描述时无法判断，保守展示；有描述却解析不出则不展示。
    if (weeks.isEmpty) return zcd == null || zcd.trim().isEmpty;
    return weeks.contains(week);
  }

  static Set<int> _weeksInGroup(String group) {
    final oddOnly = group.contains('单');
    final evenOnly = group.contains('双');
    final numeric = group
        .replaceAll('单', '')
        .replaceAll('双', '')
        .replaceAll('周', '')
        .replaceAll('(', '')
        .replaceAll(')', '');
    final ranges = RegExp(r'(\d+)(?:\s*-\s*(\d+))?')
        .allMatches(numeric)
        .map((match) {
          final start = int.parse(match.group(1)!);
          final end = int.tryParse(match.group(2) ?? '') ?? start;
          return (start < end ? start : end, start < end ? end : start);
        })
        .toList();
    if (ranges.isEmpty) return const {};

    final out = <int>{};
    for (final range in ranges) {
      for (var w = range.$1; w <= range.$2; w++) {
        if (oddOnly && w.isEven) continue;
        if (evenOnly && w.isOdd) continue;
        if (w >= 1 && w <= 30) out.add(w);
      }
    }
    return out;
  }
}
