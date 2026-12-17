package com.hzuu.hzu_timetable.data.api

/**
 * 解析正方教务 `zcd` 周次描述，例如：
 * - `1-16周`
 * - `1-12周,14-16周`
 * - `1-16周(单)` / `2-16周(双)`
 * - `1-5,7-11周(单)`（无「周」的分段与后续带「周」的分段同组，单双周作用于整组）
 * - `2-4周(双),5-18周`
 */
object WeekPattern {
    fun weeksOf(zcd: String?): Set<Int> {
        val raw = zcd?.trim().orEmpty()
        if (raw.isEmpty()) return emptySet()

        // 去掉「(13-13节)」这类节次说明，避免把节次数字误当成周次。
        val cleaned = raw
            .replace(Regex("""\([^)]*节[^)]*\)"""), "")
            .replace(Regex("""\s+"""), "")
        if (cleaned.isEmpty()) return emptySet()

        val parts = cleaned.split(',').map { it.trim() }.filter { it.isNotEmpty() }
        if (parts.isEmpty()) return emptySet()

        val groups = mutableListOf<String>()
        val buf = mutableListOf<String>()
        for (part in parts) {
            buf.add(part)
            if (part.contains('周')) {
                groups.add(buf.joinToString(","))
                buf.clear()
            }
        }
        if (buf.isNotEmpty()) {
            groups.add(buf.joinToString(","))
        }

        val weeks = linkedSetOf<Int>()
        for (group in groups) {
            weeks.addAll(weeksInGroup(group))
        }
        return weeks
    }

    fun includes(zcd: String?, week: Int): Boolean {
        if (week < 1) return false
        val weeks = weeksOf(zcd)
        // 无周次描述时无法判断，保守展示；有描述却解析不出则不展示。
        if (weeks.isEmpty()) return zcd.isNullOrBlank()
        return week in weeks
    }

    private fun weeksInGroup(group: String): Set<Int> {
        val oddOnly = group.contains('单')
        val evenOnly = group.contains('双')
        val numeric = group
            .replace("单", "")
            .replace("双", "")
            .replace("周", "")
            .replace("(", "")
            .replace(")", "")
        val ranges = Regex("""(\d+)(?:\s*-\s*(\d+))?""")
            .findAll(numeric)
            .map { match ->
                val start = match.groupValues[1].toInt()
                val end = match.groupValues[2].toIntOrNull() ?: start
                minOf(start, end) to maxOf(start, end)
            }
            .toList()
        if (ranges.isEmpty()) return emptySet()

        val out = linkedSetOf<Int>()
        for ((start, end) in ranges) {
            for (w in start..end) {
                if (oddOnly && w % 2 == 0) continue
                if (evenOnly && w % 2 == 1) continue
                if (w in 1..30) out.add(w)
            }
        }
        return out
    }
}
