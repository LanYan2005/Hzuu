package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.model.GradeItem
import com.hzuu.hzu_timetable.data.model.GradePage
import org.json.JSONObject

class GradeApi(
    private val client: CampusPagedClient = CampusPagedClient(),
) {
    /**
     * 查指定学年学期成绩并翻页收齐。
     * @param previousYear true 时查上一学年同学期（由 UI 显式触发，不自动回退）。
     */
    suspend fun fetchGrades(
        sessionCookie: String,
        yearCode: String,
        semesterCode: String,
        previousYear: Boolean = false,
        pageSize: Int = 50,
    ): GradePage {
        val targetYear = if (previousYear) {
            yearCode.toIntOrNull()?.minus(1)?.toString()
                ?: return GradePage(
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
    ): GradePage {
        val all = mutableListOf<GradeItem>()
        var page = 1
        var total = 0
        var termLabel = ""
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
                        "sfzgcj" to "",
                        "cxbkjgcj" to "",
                        "kcbj" to "",
                        "pkey" to "",
                    ),
                ),
                serviceLabel = "考试成绩",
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
                all.add(item)
            }
            if (all.size >= total || itemsArr.length() == 0) break
            page++
        }
        return GradePage(
            items = all,
            total = total.coerceAtLeast(all.size),
            yearCode = yearCode,
            semesterCode = semesterCode,
            termLabel = termLabel.ifBlank { "$yearCode 学年" },
            fellBack = false,
        )
    }

    fun close() = client.close()

    companion object {
        const val PATH = "/jwglxt/cjcx/cjcx_cxXsgrcj.html?doType=query&gnmkdm=N305005"

        private fun parseItem(obj: JSONObject): GradeItem {
            val scoreText = text(obj, "cj").ifBlank { text(obj, "bfzcj") }
            return GradeItem(
                courseName = text(obj, "kcmc").ifBlank { "未命名课程" },
                courseCode = text(obj, "kch"),
                scoreText = scoreText.ifBlank { "—" },
                scoreValue = scoreText.toDoubleOrNull(),
                gpa = text(obj, "jd").toDoubleOrNull(),
                credit = text(obj, "xf").toDoubleOrNull(),
                courseNature = text(obj, "kcxzmc"),
                courseCategory = text(obj, "kclbmc"),
                examType = text(obj, "ksxz"),
                yearName = text(obj, "xnmmc"),
                termName = text(obj, "xqmmc").let { if (it.isBlank()) "" else "第${it}学期" },
                className = text(obj, "jxbmc"),
                voided = text(obj, "cjsfzf") == "是",
            )
        }

        private fun text(obj: JSONObject, key: String): String {
            if (!obj.has(key) || obj.isNull(key)) return ""
            return obj.opt(key)?.toString()?.trim().orEmpty().let {
                if (it == "null") "" else it
            }
        }
    }
}
