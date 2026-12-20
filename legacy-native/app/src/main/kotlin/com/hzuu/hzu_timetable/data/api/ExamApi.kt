package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.model.ExamItem
import com.hzuu.hzu_timetable.data.model.ExamPage
import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit

class ExamApi(
    private val client: CampusPagedClient = CampusPagedClient(),
) {
    /**
     * 查指定学年学期考试安排。
     * @param previousYear true 时查上一学年同学期（由 UI 显式触发，不自动回退）。
     */
    suspend fun fetchExams(
        sessionCookie: String,
        yearCode: String,
        semesterCode: String,
        previousYear: Boolean = false,
        pageSize: Int = 50,
    ): ExamPage {
        val targetYear = if (previousYear) {
            yearCode.toIntOrNull()?.minus(1)?.toString()
                ?: return ExamPage(
                    items = emptyList(),
                    total = 0,
                    yearCode = yearCode,
                    semesterCode = semesterCode,
                    termLabel = "上学年",
                    fellBack = true,
                )
        } else {
            yearCode
        }
        return fetchTerm(sessionCookie, targetYear, semesterCode, pageSize)
            .copy(fellBack = previousYear)
    }

    private suspend fun fetchTerm(
        sessionCookie: String,
        yearCode: String,
        semesterCode: String,
        pageSize: Int,
    ): ExamPage {
        val all = mutableListOf<ExamItem>()
        var page = 1
        var total = 0
        var termLabel = ""
        var batchName = ""
        var guard = 0
        while (guard < 20) {
            guard++
            val json = client.postPage(
                pathAndQuery = PATH,
                sessionCookie = sessionCookie,
                form = CampusPagedClient.pagingForm(
                    page = page,
                    pageSize = pageSize,
                    sortName = " ",
                    sortOrder = "asc",
                    time = page,
                    extra = mapOf(
                        "xnm" to yearCode,
                        "xqm" to semesterCode,
                        "ksmcdmb_id" to "",
                        "kch" to "",
                        "kc" to "",
                        "ksrq" to "",
                        "kkbm_id" to "",
                    ),
                ),
                serviceLabel = "考试时间",
            )
            val itemsArr = CampusPagedClient.itemsOf(json)
            total = CampusPagedClient.totalOf(json)
            for (i in 0 until itemsArr.length()) {
                val obj = itemsArr.optJSONObject(i) ?: continue
                val item = parseItem(obj)
                if (termLabel.isBlank()) {
                    termLabel = listOf(item.yearName, item.termName)
                        .filter { it.isNotBlank() }
                        .joinToString(" · ")
                        .ifBlank { "$yearCode / $semesterCode" }
                }
                if (batchName.isBlank() && item.batchName.isNotBlank()) {
                    batchName = item.batchName
                }
                all.add(item)
            }
            if (all.size >= total || itemsArr.length() == 0) break
            page++
        }
        val sorted = all.sortedWith(
            compareBy<ExamItem> { it.startAt ?: LocalDateTime.MAX }
                .thenBy { it.courseName },
        )
        return ExamPage(
            items = sorted,
            total = total.coerceAtLeast(sorted.size),
            yearCode = yearCode,
            semesterCode = semesterCode,
            termLabel = termLabel.ifBlank { "$yearCode 学年" },
            batchName = batchName,
            fellBack = false,
        )
    }

    fun close() = client.close()

    companion object {
        const val PATH = "/jwglxt/kwgl/kscx_cxXsksxxIndex.html?doType=query&gnmkdm=N358105"

        // 2026-01-17(08:30-10:00)
        private val kssjRegex = Regex(
            """(\d{4}-\d{2}-\d{2})\((\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})\)""",
        )
        private val dateFmt = DateTimeFormatter.ofPattern("yyyy-MM-dd")
        private val timeFmt = DateTimeFormatter.ofPattern("H:mm")

        private fun parseItem(obj: JSONObject): ExamItem {
            val rawTime = text(obj, "kssj")
            val parsed = parseKssj(rawTime)
            return ExamItem(
                courseName = text(obj, "kcmc").ifBlank { "未命名课程" },
                courseCode = text(obj, "kch"),
                rawTime = rawTime,
                place = text(obj, "cdmc"),
                campus = text(obj, "cdxqmc").ifBlank { text(obj, "xqmc") },
                batchName = text(obj, "ksmc"),
                examMethod = text(obj, "ksfs"),
                yearName = text(obj, "xnmc"),
                termName = text(obj, "xqmmc").let { if (it.isBlank()) "" else "第${it}学期" },
                credit = text(obj, "xf").toDoubleOrNull(),
                className = text(obj, "jxbmc"),
                startAt = parsed?.first,
                endAt = parsed?.second,
            )
        }

        fun parseKssj(raw: String): Pair<LocalDateTime, LocalDateTime>? {
            val m = kssjRegex.find(raw.trim()) ?: return null
            return try {
                val date = LocalDate.parse(m.groupValues[1], dateFmt)
                val start = LocalTime.parse(m.groupValues[2], timeFmt)
                val end = LocalTime.parse(m.groupValues[3], timeFmt)
                date.atTime(start) to date.atTime(end)
            } catch (_: Exception) {
                null
            }
        }

        fun daysUntil(startAt: LocalDateTime?, now: LocalDateTime = LocalDateTime.now()): Long? {
            if (startAt == null) return null
            return ChronoUnit.DAYS.between(now.toLocalDate(), startAt.toLocalDate())
        }

        private fun text(obj: JSONObject, key: String): String {
            if (!obj.has(key) || obj.isNull(key)) return ""
            return obj.opt(key)?.toString()?.trim().orEmpty().let {
                if (it == "null") "" else it
            }
        }
    }
}
