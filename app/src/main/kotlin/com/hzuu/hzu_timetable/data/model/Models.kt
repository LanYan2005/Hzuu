package com.hzuu.hzu_timetable.data.model

import java.time.LocalDate
import java.time.LocalDateTime

data class Lesson(
    val name: String,
    val place: String,
    val teacher: String,
    val firstPeriod: Int,
    val lastPeriod: Int,
    val startsAt: String,
    val endsAt: String,
    val practice: Boolean = false,
    val weeksLabel: String? = null,
) {
    val periods: String
        get() = if (firstPeriod == lastPeriod) {
            "第 $firstPeriod 节"
        } else {
            "第 $firstPeriod–$lastPeriod 节"
        }
}

data class TimetableWeek(
    val monday: LocalDate,
    val lessonsByDay: Map<Int, List<Lesson>>,
    val weekdays: Map<String, String> = emptyMap(),
    val studentName: String? = null,
    val className: String? = null,
    val termLabel: String? = null,
) {
    fun dateAt(index: Int): LocalDate = monday.plusDays(index.toLong())

    fun lessonsAt(index: Int): List<Lesson> = lessonsByDay[index].orEmpty()
}

fun shiftDate(date: LocalDate, days: Int): LocalDate = date.plusDays(days.toLong())

data class NoticeItem(
    val id: String,
    val title: String,
    val publishedAt: String,
    val publisher: String,
    val source: String = "",
    val pinned: Boolean = false,
    val unread: Boolean = false,
    val htmlBody: String = "",
    val plainBody: String = "",
)

data class NoticePage(
    val items: List<NoticeItem>,
    val total: Int,
    val page: Int,
    val pageSize: Int,
)

data class GradeItem(
    val courseName: String,
    val courseCode: String = "",
    val scoreText: String,
    val scoreValue: Double? = null,
    val gpa: Double? = null,
    val credit: Double? = null,
    val courseNature: String = "",
    val courseCategory: String = "",
    val examType: String = "",
    val yearName: String = "",
    val termName: String = "",
    val className: String = "",
    val voided: Boolean = false,
)

data class GradePage(
    val items: List<GradeItem>,
    val total: Int,
    val yearCode: String,
    val semesterCode: String,
    val termLabel: String,
    val fellBack: Boolean = false,
) {
    val scored: List<GradeItem>
        get() = items.filter { !it.voided && it.scoreValue != null }

    val averageScore: Double?
        get() {
            val list = scored.mapNotNull { it.scoreValue }
            if (list.isEmpty()) return null
            return list.average()
        }

    val averageGpa: Double?
        get() {
            val list = scored.mapNotNull { it.gpa }
            if (list.isEmpty()) return null
            return list.average()
        }

    val totalCredits: Double?
        get() {
            val list = scored.mapNotNull { it.credit }
            if (list.isEmpty()) return null
            return list.sum()
        }
}

data class ExamItem(
    val courseName: String,
    val courseCode: String = "",
    val rawTime: String,
    val place: String = "",
    val campus: String = "",
    val batchName: String = "",
    val examMethod: String = "",
    val yearName: String = "",
    val termName: String = "",
    val credit: Double? = null,
    val className: String = "",
    val startAt: LocalDateTime? = null,
    val endAt: LocalDateTime? = null,
)

data class ExamPage(
    val items: List<ExamItem>,
    val total: Int,
    val yearCode: String,
    val semesterCode: String,
    val termLabel: String,
    val batchName: String = "",
    val fellBack: Boolean = false,
) {
    fun upcoming(now: LocalDateTime = LocalDateTime.now()): List<ExamItem> =
        items.filter { it.startAt == null || it.startAt.isAfter(now.minusMinutes(1)) }
}

data class EmptyRoomQuery(
    val campusId: String = "2",
    val week: Int,
    val weekday: Int,
    val periods: Set<Int>,
    val page: Int = 1,
    val pageSize: Int = 30,
)

data class EmptyRoomItem(
    val id: String,
    val name: String,
    val code: String = "",
    val building: String = "",
    val seats: Int? = null,
    val category: String = "",
    val campus: String = "",
    val borrowable: Boolean = false,
)

data class EmptyRoomPage(
    val items: List<EmptyRoomItem>,
    val total: Int,
    val page: Int,
    val pageSize: Int,
    val query: EmptyRoomQuery,
) {
    val hasMore: Boolean get() = page * pageSize < total
}

interface TimetableRepository {
    val referenceDate: LocalDate
    val termLabel: String
    val referenceWeek: Int
    val weekCount: Int
    suspend fun fetchWeek(week: Int): TimetableWeek
    suspend fun fetchNotices(page: Int = 1, pageSize: Int = 20): NoticePage
    suspend fun fetchGrades(previousYear: Boolean = false): GradePage
    suspend fun fetchExams(previousYear: Boolean = false): ExamPage
    suspend fun fetchEmptyRooms(query: EmptyRoomQuery): EmptyRoomPage
}

class AuthException(message: String) : Exception(message) {
    override fun toString(): String = message ?: ""
}

