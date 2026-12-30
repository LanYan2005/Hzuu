package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.model.AuthException
import com.hzuu.hzu_timetable.data.model.EvalCategory
import com.hzuu.hzu_timetable.data.model.EvalCourse
import com.hzuu.hzu_timetable.data.model.EvalForm
import com.hzuu.hzu_timetable.data.model.EvalOption
import com.hzuu.hzu_timetable.data.model.EvalPage
import com.hzuu.hzu_timetable.data.model.EvalQuestion
import com.hzuu.hzu_timetable.data.model.EvalStats
import com.hzuu.hzu_timetable.data.model.EvalStatus
import org.json.JSONObject
import java.util.Locale
import kotlin.math.round

/**
 * 学生评教（N401605），对齐教务 xspj HAR 流程。
 */
class EvalApi(
    private val client: CampusPagedClient = CampusPagedClient(),
) {
    suspend fun fetchPage(sessionCookie: String, pageSize: Int = 50): EvalPage {
        val all = mutableListOf<EvalCourse>()
        var page = 1
        var total = 0
        var guard = 0
        while (guard < 20) {
            guard++
            val json = client.postPage(
                pathAndQuery = LIST_PATH,
                sessionCookie = sessionCookie,
                form = CampusPagedClient.pagingForm(
                    page = page,
                    pageSize = pageSize,
                    sortName = "kcmc,jzgmc ",
                    sortOrder = "asc",
                    time = 0,
                ),
                serviceLabel = "学生评教",
            )
            val itemsArr = CampusPagedClient.itemsOf(json)
            total = CampusPagedClient.totalOf(json)
            for (i in 0 until itemsArr.length()) {
                val obj = itemsArr.optJSONObject(i) ?: continue
                all.add(parseCourse(obj))
            }
            if (all.size >= total || itemsArr.length() == 0) break
            page++
        }
        val stats = fetchStats(sessionCookie)
        return EvalPage(
            items = all,
            stats = stats,
            total = total.coerceAtLeast(all.size),
        )
    }

    suspend fun fetchStats(sessionCookie: String): EvalStats {
        val raw = client.postFormRaw(
            pathAndQuery = STATS_PATH,
            sessionCookie = sessionCookie,
            form = emptyMap(),
            serviceLabel = "评教进度",
            accept = "application/json, text/javascript, */*; q=0.01",
        ).trim()
        return try {
            val json = JSONObject(raw)
            EvalStats(
                pending = json.optInt("wpgs", 0),
                saved = json.optInt("bcgs", 0),
                submitted = json.optInt("tjgs", 0),
            )
        } catch (_: Exception) {
            EvalStats(pending = 0, saved = 0, submitted = 0)
        }
    }

    suspend fun fetchForm(sessionCookie: String, course: EvalCourse): EvalForm {
        val html = client.postFormRaw(
            pathAndQuery = DISPLAY_PATH,
            sessionCookie = sessionCookie,
            form = mapOf(
                "jxb_id" to course.teachingClassId,
                "kch_id" to course.courseId,
                "xsdm" to course.studentTypeCode,
                "jgh_id" to course.teacherId,
                "tjzt" to statusToTjzt(course.status),
                "pjmbmcb_id" to course.templateId,
                "sfcjlrjs" to if (course.includeTeacher) "1" else "0",
            ),
            serviceLabel = "评教问卷",
            accept = "text/html, */*; q=0.01",
        )
        if (html.length < 200 || !html.contains("table-xspj")) {
            throw AuthException("评教问卷加载失败，请确认登录状态或评教是否开放。")
        }
        return parseDisplayHtml(html, course)
    }

    suspend fun save(
        sessionCookie: String,
        form: EvalForm,
        answers: Map<String, String>,
        comment: String,
    ): String = persist(
        sessionCookie = sessionCookie,
        path = SAVE_PATH,
        form = form,
        answers = answers,
        comment = comment,
        submit = false,
        successHint = "保存成功",
    )

    suspend fun submit(
        sessionCookie: String,
        form: EvalForm,
        answers: Map<String, String>,
        comment: String,
    ): String = persist(
        sessionCookie = sessionCookie,
        path = SUBMIT_PATH,
        form = form,
        answers = answers,
        comment = comment,
        submit = true,
        successHint = "提交成功",
    )

    fun close() = client.close()

    private suspend fun persist(
        sessionCookie: String,
        path: String,
        form: EvalForm,
        answers: Map<String, String>,
        comment: String,
        submit: Boolean,
        successHint: String,
    ): String {
        validateAnswers(form, answers)
        val score = computeScore(form, answers)
        runChecks(sessionCookie, form, score)
        val body = buildSubmitForm(
            form = form,
            answers = answers,
            comment = comment,
            submit = submit,
        )
        val raw = client.postFormRaw(
            pathAndQuery = path,
            sessionCookie = sessionCookie,
            form = body,
            serviceLabel = if (submit) "提交评教" else "保存评教",
            accept = "application/json, text/javascript, */*; q=0.01",
        ).trim()
        val message = unwrapJsonString(raw)
        if (!message.contains(successHint)) {
            throw AuthException(message.ifBlank { "评教操作失败，请稍后重试。" })
        }
        return message
    }

    private suspend fun runChecks(
        sessionCookie: String,
        form: EvalForm,
        score: Double,
    ) {
        val bfzpf = String.format(Locale.US, "%.2f", score)
        val sftf = client.postFormRaw(
            pathAndQuery = SFTF_PATH,
            sessionCookie = sessionCookie,
            form = mapOf(
                "bfzpf" to bfzpf,
                "jxb_id" to form.course.teachingClassId,
                "jgh_id" to form.course.teacherId,
            ),
            serviceLabel = "评教校验",
            accept = "application/json, text/javascript, */*; q=0.01",
        ).trim()
        ensureCheckOk(sftf, "评分校验未通过")

        val insjjg = client.postFormRaw(
            pathAndQuery = INSJJG_PATH,
            sessionCookie = sessionCookie,
            form = emptyMap(),
            serviceLabel = "评教校验",
            accept = "application/json, text/javascript, */*; q=0.01",
        ).trim()
        ensureCheckOk(insjjg, "评教结果校验未通过")

        val inmffz = client.postFormRaw(
            pathAndQuery = INMFFZ_PATH,
            sessionCookie = sessionCookie,
            form = mapOf(
                "xspfb_id" to "",
                "jxb_id" to form.course.teachingClassId,
                "bfzpf" to bfzpf,
            ),
            serviceLabel = "评教校验",
            accept = "application/json, text/javascript, */*; q=0.01",
        ).trim()
        ensureCheckOk(inmffz, "分值规则校验未通过", allowEmpty = true)
    }

    private fun ensureCheckOk(raw: String, fallback: String, allowEmpty: Boolean = false) {
        val text = unwrapJsonString(raw).trim()
        if (allowEmpty && text.isEmpty()) return
        if (text == "0" || text.equals("false", ignoreCase = true) || text == "\"0\"") return
        if (text == "1" || text.equals("true", ignoreCase = true)) {
            throw AuthException(fallback)
        }
        // 部分环境直接回数字 0；其它非空字符串视为错误说明
        text.toIntOrNull()?.let { code ->
            if (code == 0) return
            throw AuthException(fallback)
        }
        if (text.isNotEmpty() && text != "null") {
            throw AuthException(text)
        }
    }

    private fun validateAnswers(form: EvalForm, answers: Map<String, String>) {
        val missing = form.questions.filter { q ->
            q.required && answers[q.indicatorId].isNullOrBlank()
        }
        if (missing.isNotEmpty()) {
            throw AuthException("还有 ${missing.size} 道必答题未选择。")
        }
        for (q in form.questions) {
            val selected = answers[q.indicatorId] ?: continue
            if (q.options.none { it.gradeItemId == selected }) {
                throw AuthException("题目选项无效，请重新选择。")
            }
        }
    }

    companion object {
        const val LIST_PATH = "/jwglxt/xspjgl/xspj_cxXspjIndex.html?doType=query&gnmkdm=N401605"
        const val STATS_PATH = "/jwglxt/xspjgl/xspj_cxXspjqk.html?gnmkdm=N401605"
        const val DISPLAY_PATH = "/jwglxt/xspjgl/xspj_cxXspjDisplay.html?gnmkdm=N401605"
        const val SFTF_PATH = "/jwglxt/xspjgl/xspj_cxSftf.html?gnmkdm=N401605"
        const val INSJJG_PATH = "/jwglxt/xspjgl/xspj_cxInsjjg.html?gnmkdm=N401605"
        const val INMFFZ_PATH = "/jwglxt/xspjgl/xspj_cxInmffz.html?gnmkdm=N401605"
        const val SAVE_PATH = "/jwglxt/xspjgl/xspj_bcXspj.html?gnmkdm=N401605"
        const val SUBMIT_PATH = "/jwglxt/xspjgl/xspj_tjXspj.html?gnmkdm=N401605"

        private val ATTR = Regex("""([a-zA-Z0-9_-]+)="([^"]*)"""")
        private val TABLE_RE = Regex(
            """<table\b[^>]*class="[^"]*table-xspj[^"]*"[^>]*>""",
            RegexOption.IGNORE_CASE,
        )
        private val TR_RE = Regex(
            """<tr\b[^>]*class="[^"]*tr-xspj[^"]*"[^>]*>""",
            RegexOption.IGNORE_CASE,
        )
        private val RADIO_RE = Regex(
            """<input\b[^>]*type="radio"[^>]*>""",
            RegexOption.IGNORE_CASE,
        )

        fun computeScore(form: EvalForm, answers: Map<String, String>): Double {
            var total = 0.0
            for (category in form.categories) {
                var cat = 0.0
                for (question in category.questions) {
                    val selected = answers[question.indicatorId] ?: continue
                    val option = question.options.firstOrNull { it.gradeItemId == selected } ?: continue
                    cat += question.weight * option.score
                }
                total += category.weight * cat
            }
            return round(total * 100.0) / 100.0
        }

        fun buildSubmitForm(
            form: EvalForm,
            answers: Map<String, String>,
            comment: String,
            submit: Boolean,
        ): Map<String, String> = buildMap {
            put("ztpjbl", form.overallRatio.ifBlank { "100" })
            put("jszdpjbl", form.teacherRatio.ifBlank { "0" })
            put("xykzpjbl", form.collegeRatio.ifBlank { "0" })
            put("jxb_id", form.course.teachingClassId)
            put("kch_id", form.course.courseId)
            put("jgh_id", form.course.teacherId)
            put("xsdm", form.course.studentTypeCode)
            put("tjzt", if (submit) "1" else "0")
            put("sfbhmgc", form.anonymous.ifBlank { "0" })

            put("modelList[0].pjmbmcb_id", form.templateId)
            put("modelList[0].pjmbmc", form.templateName)
            put("modelList[0].xspfb_id", "")
            put("modelList[0].pjdxdm", form.targetCode.ifBlank { "01" })
            put("modelList[0].fxzgf", "")
            put("modelList[0].py", comment.trim().take(500))
            put("modelList[0].sfbhmgc", form.anonymous.ifBlank { "0" })
            put("modelList[0].pjzt", if (submit) "1" else "1")

            form.categories.forEachIndexed { catIndex, category ->
                put("modelList[0].xspjList[$catIndex].pjzbxm_id", category.indicatorId)
                category.questions.forEachIndexed { qIndex, question ->
                    val selected = answers.getValue(question.indicatorId)
                    val prefix = "modelList[0].xspjList[$catIndex].childXspjList[$qIndex]"
                    put("$prefix.zsmbmcb_id", question.templateId)
                    put("$prefix.pjzbxm_id", question.indicatorId)
                    put("$prefix.pfdjdmb_id", question.gradeDictId)
                    put("$prefix.pfdjdmxmb_id", selected)
                }
            }
        }

        fun parseDisplayHtml(html: String, course: EvalCourse): EvalForm {
            val rootAttrs = findRootMeta(html)
            val templateId = rootAttrs["pjmbmcb_id"]
                ?.ifBlank { null }
                ?: course.templateId.ifBlank { throw AuthException("问卷模板缺失。") }
            val templateName = rootAttrs["pjmbmc"].orEmpty()
                .ifBlank { "学生评教" }
            val categories = mutableListOf<EvalCategory>()

            val tables = TABLE_RE.findAll(html).toList()
            for (tableMatch in tables) {
                val tableTag = tableMatch.value
                val tableAttrs = parseAttrs(tableTag)
                val parentId = tableAttrs["data-pjzbxm_id"] ?: continue
                val parentWeight = tableAttrs["data-qzz"]?.toDoubleOrNull() ?: 0.0
                val title = findCategoryTitle(html, tableMatch.range.first)
                val tableEnd = findMatchingClose(html, tableMatch.range.last + 1, "table")
                val tableHtml = html.substring(tableMatch.range.first, tableEnd)
                val questions = parseQuestions(tableHtml, templateId)
                if (questions.isEmpty()) continue
                categories.add(
                    EvalCategory(
                        indicatorId = parentId,
                        title = title.ifBlank { "评教指标" },
                        weight = parentWeight,
                        questions = questions,
                    ),
                )
            }
            if (categories.isEmpty()) {
                throw AuthException("未能解析评教题目，请稍后重试。")
            }

            val comment = parseComment(html)

            val tjzt = Regex(
                """name="xspjKcModel\.tjzt"[^>]*value="([^"]*)"""",
                RegexOption.IGNORE_CASE,
            ).find(html)?.groupValues?.getOrNull(1)
                ?: statusToTjzt(course.status)

            val resolvedCourse = course.copy(
                teachingClassId = rootAttrs["jxb_id"] ?: course.teachingClassId,
                courseId = rootAttrs["kch_id"] ?: course.courseId,
                teacherId = rootAttrs["jgh_id"] ?: course.teacherId,
                studentTypeCode = rootAttrs["xsdm"] ?: course.studentTypeCode,
                templateId = templateId,
                status = tjztToStatus(tjzt),
            )

            return EvalForm(
                course = resolvedCourse,
                templateId = templateId,
                templateName = templateName,
                targetCode = rootAttrs["pjdxdm"].orEmpty().ifBlank { "01" },
                overallRatio = rootAttrs["ztpjbl"].orEmpty().ifBlank { "100" },
                teacherRatio = rootAttrs["jszdpjbl"].orEmpty().ifBlank { "0" },
                collegeRatio = rootAttrs["xykzpjbl"].orEmpty().ifBlank { "0" },
                anonymous = Regex(
                    """name="sfbhmgc"[^>]*value="([^"]*)"""",
                    RegexOption.IGNORE_CASE,
                ).find(html)?.groupValues?.getOrNull(1).orEmpty().ifBlank { "0" },
                comment = comment,
                categories = categories,
                readonly = resolvedCourse.status == EvalStatus.Submitted,
            )
        }

        private fun parseQuestions(tableHtml: String, fallbackTemplateId: String): List<EvalQuestion> {
            val questions = mutableListOf<EvalQuestion>()
            val rows = TR_RE.findAll(tableHtml).toList()
            for (rowMatch in rows) {
                val rowTag = rowMatch.value
                val attrs = parseAttrs(rowTag)
                val indicatorId = attrs["data-pjzbxm_id"] ?: continue
                val templateId = attrs["data-zsmbmcb_id"].orEmpty().ifBlank { fallbackTemplateId }
                val gradeDictId = attrs["data-pfdjdmb_id"] ?: continue
                val weight = attrs["data-qzz"]?.toDoubleOrNull() ?: 0.0
                val required = attrs["data-sfbt"] != "0"
                val rowEnd = findMatchingClose(tableHtml, rowMatch.range.last + 1, "tr")
                val rowHtml = tableHtml.substring(rowMatch.range.first, rowEnd)
                val title = extractQuestionTitle(rowHtml)
                val options = parseOptions(rowHtml)
                if (options.isEmpty()) continue
                val selected = options.firstOrNull { it.second }?.first?.gradeItemId
                questions.add(
                    EvalQuestion(
                        indicatorId = indicatorId,
                        templateId = templateId,
                        gradeDictId = gradeDictId,
                        title = title.ifBlank { "评教题目" },
                        weight = weight,
                        required = required,
                        options = options.map { it.first },
                        selectedGradeItemId = selected,
                    ),
                )
            }
            return questions
        }

        private fun parseOptions(rowHtml: String): List<Pair<EvalOption, Boolean>> {
            val result = mutableListOf<Pair<EvalOption, Boolean>>()
            for (match in RADIO_RE.findAll(rowHtml)) {
                val tag = match.value
                val attrs = parseAttrs(tag)
                val gradeItemId = attrs["data-pfdjdmxmb_id"] ?: continue
                val score = attrs["data-dyf"]?.toDoubleOrNull() ?: continue
                val checked = tag.contains("checked", ignoreCase = true)
                val after = rowHtml.substring(match.range.last + 1, (match.range.last + 180).coerceAtMost(rowHtml.length))
                val label = Regex(
                    """<span>\s*([^<]+?)\s*</span>""",
                    RegexOption.IGNORE_CASE,
                ).find(after)?.groupValues?.getOrNull(1)?.trim().orEmpty()
                    .ifBlank { scoreToLabel(score) }
                result.add(EvalOption(gradeItemId = gradeItemId, score = score, label = label) to checked)
            }
            if (result.isNotEmpty()) return result

            // 已提交页不再下发 radio，只回显档位文案（如「优秀」「良好」）。
            val readonlyLabel = extractReadonlyAnswerLabel(rowHtml) ?: return emptyList()
            val option = EvalOption(
                gradeItemId = "readonly:$readonlyLabel",
                score = labelToScore(readonlyLabel),
                label = readonlyLabel,
            )
            return listOf(option to true)
        }

        private fun extractReadonlyAnswerLabel(rowHtml: String): String? {
            val tds = Regex(
                """<td\b[^>]*>(.*?)</td>""",
                setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL),
            ).findAll(rowHtml).toList()
            if (tds.size < 2) return null
            val label = stripTags(tds[1].groupValues[1])
                .replace(Regex("""^\*\s*"""), "")
                .trim()
            return label.takeIf { it.isNotBlank() && it != "*" }
        }

        private fun parseComment(html: String): String {
            val fromTextarea = Regex(
                """<textarea\b[^>]*name="py"[^>]*>(.*?)</textarea>""",
                setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL),
            ).find(html)?.groupValues?.getOrNull(1).orEmpty().trim()
            if (fromTextarea.isNotBlank()) return fromTextarea

            val pyDiv = Regex(
                """id="pyDiv"[^>]*>(.*?)</div>\s*</div>""",
                setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL),
            ).find(html)?.groupValues?.getOrNull(1).orEmpty()
            if (pyDiv.isBlank()) return ""
            val text = stripTags(pyDiv)
                .replace(Regex("""^评语[:：]?\s*"""), "")
                .trim()
            return text.takeUnless { it.isBlank() || it == "无评语!" || it == "无评语" }.orEmpty()
        }

        private fun scoreToLabel(score: Double): String = when {
            score >= 90 -> "优秀"
            score >= 80 -> "良好"
            score >= 60 -> "合格"
            else -> "不合格"
        }

        private fun labelToScore(label: String): Double = when {
            label.contains("优秀") -> 95.0
            label.contains("良好") -> 80.0
            label.contains("中等") -> 70.0
            label.contains("合格") || label.contains("及格") -> 70.0
            label.contains("不及格") || label.contains("不合格") -> 50.0
            else -> label.toDoubleOrNull() ?: 0.0
        }

        private fun extractQuestionTitle(rowHtml: String): String {
            val td = Regex(
                """<td\b[^>]*>(.*?)</td>""",
                setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL),
            ).find(rowHtml)?.groupValues?.getOrNull(1).orEmpty()
            return stripTags(td)
                .replace(Regex("""^\*\s*"""), "")
                .trim()
        }

        private fun findCategoryTitle(html: String, tableStart: Int): String {
            val window = html.substring((tableStart - 400).coerceAtLeast(0), tableStart)
            val p = Regex(
                """<p\b[^>]*>\s*([^<]{2,40})\s*</p>\s*</blockquote>\s*$""",
                setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL),
            ).find(window)?.groupValues?.getOrNull(1)?.trim()
            if (!p.isNullOrBlank()) return p
            return Regex(
                """>([^<>]{2,30})</(?:p|div|span|h\d)>""",
                RegexOption.IGNORE_CASE,
            ).findAll(window).lastOrNull()?.groupValues?.getOrNull(1)?.trim().orEmpty()
        }

        private fun findRootMeta(html: String): Map<String, String> {
            val keys = listOf(
                "ztpjbl", "jszdpjbl", "xykzpjbl", "jgh_id", "xsdm",
                "kch_id", "jxb_id", "pjmbmc", "pjmbmcb_id", "pjdxdm",
            )
            val found = mutableMapOf<String, String>()
            for (key in keys) {
                val m = Regex("""data-$key="([^"]*)"""", RegexOption.IGNORE_CASE).find(html)
                if (m != null) found[key] = m.groupValues[1]
            }
            return found
        }

        private fun parseAttrs(tag: String): Map<String, String> =
            ATTR.findAll(tag).associate { it.groupValues[1].lowercase() to it.groupValues[2] }

        private fun findMatchingClose(html: String, from: Int, tag: String): Int {
            val open = Regex("""<$tag\b""", RegexOption.IGNORE_CASE)
            val close = Regex("""</$tag\s*>""", RegexOption.IGNORE_CASE)
            var depth = 1
            var i = from
            while (i < html.length && depth > 0) {
                val nextOpen = open.find(html, i)
                val nextClose = close.find(html, i) ?: return html.length
                if (nextOpen != null && nextOpen.range.first < nextClose.range.first) {
                    depth++
                    i = nextOpen.range.last + 1
                } else {
                    depth--
                    i = nextClose.range.last + 1
                    if (depth == 0) return i
                }
            }
            return html.length
        }

        private fun stripTags(html: String): String =
            html.replace(Regex("<[^>]+>"), " ")
                .replace("&nbsp;", " ")
                .replace("&amp;", "&")
                .replace(Regex("\\s+"), " ")
                .trim()

        private fun unwrapJsonString(raw: String): String {
            val trimmed = raw.trim()
            if (trimmed.startsWith("\"") && trimmed.endsWith("\"")) {
                return try {
                    JSONObject("{\"v\":$trimmed}").optString("v", trimmed.trim('"'))
                } catch (_: Exception) {
                    trimmed.trim('"')
                }
            }
            return trimmed
        }

        private fun parseCourse(obj: JSONObject): EvalCourse {
            val tjzt = text(obj, "tjzt")
            return EvalCourse(
                teachingClassId = text(obj, "jxb_id"),
                courseId = text(obj, "kch_id"),
                teacherId = text(obj, "jgh_id"),
                studentTypeCode = text(obj, "xsdm").ifBlank { "01" },
                courseName = text(obj, "kcmc").ifBlank { "未命名课程" },
                teacherName = text(obj, "jsxm").ifBlank { text(obj, "jzgmc") },
                className = text(obj, "jxbmc"),
                place = text(obj, "jxdd"),
                status = tjztToStatus(tjzt),
                templateId = text(obj, "pjmbmcb_id"),
                includeTeacher = text(obj, "sfcjlrjs") != "0",
            )
        }

        private fun tjztToStatus(tjzt: String): EvalStatus = when (tjzt.trim()) {
            "1" -> EvalStatus.Submitted
            "0" -> EvalStatus.Saved
            else -> EvalStatus.Pending
        }

        private fun statusToTjzt(status: EvalStatus): String = when (status) {
            EvalStatus.Submitted -> "1"
            EvalStatus.Saved -> "0"
            EvalStatus.Pending -> "-1"
        }

        private fun text(obj: JSONObject, key: String): String {
            if (!obj.has(key) || obj.isNull(key)) return ""
            return obj.opt(key)?.toString()?.trim().orEmpty().let {
                if (it == "null") "" else it
            }
        }
    }
}
