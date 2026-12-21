package com.hzuu.hzu_timetable.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import com.hzuu.hzu_timetable.data.model.Lesson
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import java.time.LocalDate
import java.time.LocalTime
import kotlinx.coroutines.delay

enum class LessonStatus { Upcoming, Ongoing, Done }

fun minutesOf(hhmm: String): Int? {
    val parts = hhmm.split(':')
    if (parts.size != 2) return null
    val hh = parts[0].toIntOrNull() ?: return null
    val mm = parts[1].toIntOrNull() ?: return null
    return hh * 60 + mm
}

fun nowMinutes(): Int = LocalTime.now().let { it.hour * 60 + it.minute }

/** 每分钟刷新一次当前时刻，驱动「上课中 / 待上课」状态。 */
@Composable
fun rememberNowMinutes(tickMs: Long = 30_000L): Int {
    var minutes by remember { mutableIntStateOf(nowMinutes()) }
    LaunchedEffect(Unit) {
        while (true) {
            minutes = nowMinutes()
            delay(tickMs)
        }
    }
    return minutes
}

fun todayLessonsOf(week: TimetableWeek?): List<Lesson> {
    if (week == null) return emptyList()
    val today = LocalDate.now()
    for (day in 0 until 7) {
        if (week.dateAt(day) == today) return week.lessonsAt(day)
    }
    return emptyList()
}

fun lessonStatus(lesson: Lesson, nowMinutes: Int = nowMinutes()): LessonStatus {
    val start = minutesOf(lesson.startsAt) ?: return LessonStatus.Upcoming
    val end = minutesOf(lesson.endsAt) ?: return LessonStatus.Upcoming
    return when {
        nowMinutes < start -> LessonStatus.Upcoming
        nowMinutes <= end -> LessonStatus.Ongoing
        else -> LessonStatus.Done
    }
}

fun statusLabel(status: LessonStatus): String = when (status) {
    LessonStatus.Upcoming -> "待上课"
    LessonStatus.Ongoing -> "上课中"
    LessonStatus.Done -> "已结束"
}

/** 当前正在上的课。 */
fun currentLesson(lessons: List<Lesson>, nowMinutes: Int = nowMinutes()): Lesson? =
    lessons.firstOrNull { lessonStatus(it, nowMinutes) == LessonStatus.Ongoing }

/** 下一节尚未开始的课。 */
fun nextUpcomingLesson(lessons: List<Lesson>, nowMinutes: Int = nowMinutes()): Lesson? =
    lessons.firstOrNull { lessonStatus(it, nowMinutes) == LessonStatus.Upcoming }

/**
 * 首页/今日焦点课：优先「上课中」，否则「下一节待上」。
 * （旧逻辑把未结束的课都当「下一节」，上课期间会误显示成待开始。）
 */
fun focusLesson(lessons: List<Lesson>, nowMinutes: Int = nowMinutes()): Lesson? =
    currentLesson(lessons, nowMinutes) ?: nextUpcomingLesson(lessons, nowMinutes)

/** 兼容旧调用。 */
fun upcomingLesson(lessons: List<Lesson>, nowMinutes: Int = nowMinutes()): Lesson? =
    focusLesson(lessons, nowMinutes)

/** 今日课表摘要文案。 */
fun todaySummaryLine(lessons: List<Lesson>, nowMinutes: Int = nowMinutes()): String {
    if (lessons.isEmpty()) return "今天没有课程安排"
    val ongoing = currentLesson(lessons, nowMinutes)
    if (ongoing != null) {
        return "正在上课 · ${ongoing.startsAt}–${ongoing.endsAt} ${ongoing.name}"
    }
    val next = nextUpcomingLesson(lessons, nowMinutes)
    return if (next == null) {
        "今日课已上完 · 共 ${lessons.size} 节"
    } else {
        "共 ${lessons.size} 节课 · 下一节 ${next.startsAt}–${next.endsAt} ${next.name}"
    }
}

fun todayStatusTitle(lessons: List<Lesson>, nowMinutes: Int = nowMinutes()): String {
    if (lessons.isEmpty()) return "今日无课"
    currentLesson(lessons, nowMinutes)?.let { return "正在上课" }
    return if (nextUpcomingLesson(lessons, nowMinutes) == null) "今日课已上完" else "今日还有课"
}

fun todayStatusChip(lessons: List<Lesson>, nowMinutes: Int = nowMinutes()): String = when {
    lessons.isEmpty() -> "无课"
    currentLesson(lessons, nowMinutes) != null -> "上课中"
    nextUpcomingLesson(lessons, nowMinutes) != null -> "待上课"
    else -> "已上完"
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
