package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.model.Lesson
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import org.json.JSONObject
import java.time.LocalDate

class TimetableParser {
    fun parse(json: JSONObject, monday: LocalDate, week: Int): TimetableWeek {
        val rawLessons = json.optJSONArray("kbList")
            ?: throw IllegalArgumentException("课表响应缺少 kbList 课程列表。")

        val days = linkedMapOf<Int, MutableList<Lesson>>()
        for (i in 0 until rawLessons.length()) {
            val item = rawLessons.optJSONObject(i) ?: continue
            // 教务一次返回整学期课表，必须按 zcd 周次过滤，否则 1–12 周的课会误出现在 14 周。
            val zcd = asText(item.opt("zcd"))
            if (!WeekPattern.includes(zcd.ifBlank { null }, week)) {
                continue
            }
            val weekday = asInt(item.opt("xqj"))
            val bounds = periodBounds(item)
            val first = bounds?.first ?: asInt(item.opt("jcs"))
            val last = bounds?.second
                ?: asInt(item.opt("jce"))
                ?: first?.let { it + (asInt(item.opt("zxs")) ?: 1) - 1 }
            if (weekday == null || weekday < 1 || weekday > 7 || first == null) {
                continue
            }
            val startPeriod = first.coerceIn(1, 99)
            val endPeriod = (last ?: first).coerceIn(startPeriod, 99)
            val (startsAt, endsAt) = periodTime(startPeriod, endPeriod)
            days.getOrPut(weekday - 1) { mutableListOf() }.add(
                Lesson(
                    name = asText(item.opt("kcmc"), fallback = "未命名课程"),
                    place = asText(item.opt("cdmc"), fallback = "地点待定"),
                    teacher = asText(item.opt("xm"), fallback = "教师待定"),
                    firstPeriod = startPeriod,
                    lastPeriod = endPeriod,
                    startsAt = startsAt,
                    endsAt = endsAt,
                    practice = asText(item.opt("kclbmc")).contains("实践"),
                    weeksLabel = zcd.ifBlank { null },
                ),
            )
        }

        for (lessons in days.values) {
            lessons.sortBy { it.firstPeriod }
        }

        val student = itemObject(json.opt("xsxx"))
        val name = student?.opt("XM")
        val className = student?.opt("BJMC")
        val term = student?.opt("XNMC")
        val termSuffix = student?.opt("XQMMC")
        val sectionNames = itemObject(json.opt("xqjmcMap"))
        val weekdays = linkedMapOf<String, String>()
        if (sectionNames != null) {
            val keys = sectionNames.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                weekdays[key] = asText(sectionNames.opt(key), fallback = "周$key")
            }
        }

        return TimetableWeek(
            monday = monday,
            lessonsByDay = days.mapValues { it.value.toList() },
            weekdays = weekdays,
            studentName = (name as? String)?.trim()?.takeIf { it.isNotEmpty() },
            className = (className as? String)?.trim()?.takeIf { it.isNotEmpty() },
            termLabel = joinTerm(term, termSuffix),
        )
    }

    fun parse(jsonText: String, monday: LocalDate, week: Int): TimetableWeek =
        parse(JSONObject(jsonText), monday, week)

    private fun periodBounds(item: JSONObject): Pair<Int, Int>? {
        val raw = (item.opt("jc") ?: item.opt("jcor") ?: "").toString()
        val matches = Regex("\\d+").findAll(raw).map { it.value.toInt() }.toList()
        if (matches.isEmpty()) return null
        return if (matches.size == 1) {
            matches[0] to matches[0]
        } else {
            matches.first() to matches.last()
        }
    }

    private fun itemObject(value: Any?): JSONObject? = when (value) {
        is JSONObject -> value
        is Map<*, *> -> JSONObject(value)
        else -> null
    }

    private fun asInt(value: Any?): Int? = when (value) {
        is Number -> value.toInt()
        null, JSONObject.NULL -> null
        else -> value.toString().toIntOrNull()
    }

    private fun asText(value: Any?, fallback: String = ""): String {
        if (value == null || value == JSONObject.NULL) return fallback
        val text = value.toString().trim()
        return if (text.isEmpty() || text == "null") fallback else text
    }

    private fun joinTerm(year: Any?, semester: Any?): String? {
        val parts = buildList {
            if (year is String && year.isNotEmpty()) add(year)
            if (semester is String && semester.isNotEmpty()) add(semester)
        }
        return parts.takeIf { it.isNotEmpty() }?.joinToString(" · ")
    }

    private fun periodTime(first: Int, last: Int): Pair<String, String> {
        val start = when {
            first == 1 -> "08:00"
            first <= 2 -> "08:55"
            first <= 4 -> "10:00"
            first <= 6 -> "14:30"
            first <= 8 -> "16:25"
            else -> "19:30"
        }
        val end = when {
            last <= 2 -> "09:40"
            last <= 4 -> "11:40"
            last <= 6 -> "16:10"
            last <= 8 -> "18:10"
            else -> "21:15"
        }
        return start to end
    }
}
