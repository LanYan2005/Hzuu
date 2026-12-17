package com.hzuu.hzu_timetable.ui

import com.hzuu.hzu_timetable.data.model.Lesson
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import java.time.LocalDate
import java.time.LocalTime

enum class LessonStatus { Upcoming, Ongoing, Done }

fun minutesOf(hhmm: String): Int? {
    val parts = hhmm.split(':')
    if (parts.size != 2) return null
    val hh = parts[0].toIntOrNull() ?: return null
    val mm = parts[1].toIntOrNull() ?: return null
    return hh * 60 + mm
}

fun todayLessonsOf(week: TimetableWeek?): List<Lesson> {
    if (week == null) return emptyList()
    val today = LocalDate.now()
    for (day in 0 until 7) {
        if (week.dateAt(day) == today) return week.lessonsAt(day)
    }
    return emptyList()
}

fun lessonStatus(lesson: Lesson, nowMinutes: Int = LocalTime.now().let { it.hour * 60 + it.minute }): LessonStatus {
    val start = minutesOf(lesson.startsAt) ?: return LessonStatus.Upcoming
    val end = minutesOf(lesson.endsAt) ?: return LessonStatus.Upcoming
    return when {
        nowMinutes < start -> LessonStatus.Upcoming
        nowMinutes < end -> LessonStatus.Ongoing
        else -> LessonStatus.Done
    }
}

fun upcomingLesson(lessons: List<Lesson>): Lesson? {
    val nowMinutes = LocalTime.now().let { it.hour * 60 + it.minute }
    return lessons.firstOrNull { lesson ->
        val end = minutesOf(lesson.endsAt)
        end != null && end > nowMinutes
    }
}

/** 今日课表摘要文案：有课 / 没课 / 已上完。 */
fun todaySummaryLine(lessons: List<Lesson>): String {
    if (lessons.isEmpty()) return "今天没有课程安排"
    val next = upcomingLesson(lessons)
    return if (next == null) {
        "今日课已上完 · 共 ${lessons.size} 节"
    } else {
        "共 ${lessons.size} 节课 · 下一节 ${next.startsAt} ${next.name}"
    }
}

fun todayStatusTitle(lessons: List<Lesson>): String {
    if (lessons.isEmpty()) return "今日无课"
    return if (upcomingLesson(lessons) == null) "今日课已上完" else "今日还有课"
}

data class CourseSummary(
    val name: String,
    val teacher: String,
    val places: List<String>,
    val practice: Boolean,
    val periodsLabel: String,
)

fun aggregateCourses(week: TimetableWeek?): List<CourseSummary> {
    if (week == null) return emptyList()
    val map = linkedMapOf<String, MutableList<Lesson>>()
    for (day in 0 until 7) {
        for (lesson in week.lessonsAt(day)) {
            map.getOrPut(lesson.name) { mutableListOf() }.add(lesson)
        }
    }
    return map.map { (name, lessons) ->
        val teacher = lessons.map { it.teacher }.firstOrNull { it.isNotBlank() } ?: "教师待定"
        val places = lessons.map { it.place }.filter { it.isNotBlank() }.distinct()
        val practice = lessons.any { it.practice }
        val periodBits = lessons
            .map { it.periods }
            .distinct()
            .take(3)
            .joinToString(" · ")
        CourseSummary(
            name = name,
            teacher = teacher,
            places = places,
            practice = practice,
            periodsLabel = periodBits.ifBlank { "节次见周课表" },
        )
    }.sortedBy { it.name }
}
