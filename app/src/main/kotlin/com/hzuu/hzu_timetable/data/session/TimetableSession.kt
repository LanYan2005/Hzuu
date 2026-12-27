package com.hzuu.hzu_timetable.data.session

import android.content.Context
import com.hzuu.hzu_timetable.data.api.EmptyRoomApi
import com.hzuu.hzu_timetable.data.api.EvalApi
import com.hzuu.hzu_timetable.data.api.ExamApi
import com.hzuu.hzu_timetable.data.api.GradeApi
import com.hzuu.hzu_timetable.data.api.HzuTimetableApi
import com.hzuu.hzu_timetable.data.api.NoticeApi
import com.hzuu.hzu_timetable.data.auth.CampusAuthService
import com.hzuu.hzu_timetable.data.model.AuthException
import com.hzuu.hzu_timetable.data.model.EmptyRoomPage
import com.hzuu.hzu_timetable.data.model.EmptyRoomQuery
import com.hzuu.hzu_timetable.data.model.EvalCourse
import com.hzuu.hzu_timetable.data.model.EvalForm
import com.hzuu.hzu_timetable.data.model.EvalPage
import com.hzuu.hzu_timetable.data.model.ExamPage
import com.hzuu.hzu_timetable.data.model.GradePage
import com.hzuu.hzu_timetable.data.model.NoticePage
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.data.model.shiftDate
import com.hzuu.hzu_timetable.data.store.CredentialStore
import java.time.DayOfWeek
import java.time.LocalDate

class TimetableSession(
    context: Context,
    private val authService: CampusAuthService = CampusAuthService(context.applicationContext),
    private val api: HzuTimetableApi = HzuTimetableApi(),
    private val noticeApi: NoticeApi = NoticeApi(),
    private val gradeApi: GradeApi = GradeApi(),
    private val examApi: ExamApi = ExamApi(),
    private val emptyRoomApi: EmptyRoomApi = EmptyRoomApi(),
    private val evalApi: EvalApi = EvalApi(),
    private val sessionStore: CredentialStore = CredentialStore(context.applicationContext),
) : TimetableRepository {
    private var sessionCookie: String? = null
    private var yearCode: String? = null
    private var semesterCode: String? = null
    private var semesterStart: LocalDate? = null
    private var semesterWeeks: Int? = null
    private var _termLabel: String? = null
    private var initialWeek: TimetableWeek? = null

    val auth: CampusAuthService get() = authService
    fun isAuthenticated(): Boolean = sessionCookie != null

    suspend fun restoreSession(): Boolean {
        val values = sessionStore.readSession()
        if (values == null) {
            sessionStore.clearSession()
            return false
        }
        return try {
            val start = LocalDate.parse(values.getValue(CredentialStore.KEY_START))
            val weeks = values.getValue(CredentialStore.KEY_WEEKS).toInt()
            installVerifiedSession(
                sessionCookie = values.getValue(CredentialStore.KEY_SESSION_COOKIE),
                yearCode = values.getValue(CredentialStore.KEY_YEAR),
                semesterCode = values.getValue(CredentialStore.KEY_SEMESTER),
                semesterStart = start,
                semesterWeeks = weeks,
                termLabel = values.getValue(CredentialStore.KEY_TERM),
            )
            initialWeek = fetchWeek(referenceWeek)
            true
        } catch (e: AuthException) {
            if (isAuthenticationFailure(e)) {
                clear()
                false
            } else {
                throw e
            }
        } catch (_: Exception) {
            clear()
            false
        }
    }

    private fun isAuthenticationFailure(error: AuthException): Boolean {
        val message = error.message.orEmpty()
        return message.contains("登录状态已失效") ||
            message.contains("非 JSON 页面") ||
            message.contains("未认证") ||
            message.contains("登录会话已过期")
    }

    suspend fun signIn(account: String, password: String, captcha: String = "") {
        authService.signIn(account = account, password = password, captcha = captcha)
        val cookie = authService.sessionCookie()
        val year = authService.yearCode()
        val semester = authService.semesterCode()
        if (cookie == null || year == null || semester == null) {
            throw AuthException("登录响应未建立完整教务会话。")
        }
        val start = LocalDate.of(2026, 9, 7)
        val label = "$year–$semester 学年学期"
        installVerifiedSession(
            sessionCookie = cookie,
            yearCode = year,
            semesterCode = semester,
            semesterStart = start,
            semesterWeeks = 18,
            termLabel = label,
        )
        initialWeek = authService.initialWeek()
        sessionStore.saveSession(
            cookie = cookie,
            yearCode = year,
            semesterCode = semester,
            semesterStart = start,
            semesterWeeks = 18,
            termLabel = label,
        )
    }

    fun installVerifiedSession(
        sessionCookie: String,
        yearCode: String,
        semesterCode: String,
        semesterStart: LocalDate,
        semesterWeeks: Int,
        termLabel: String,
    ) {
        val cookieOk = sessionCookie.trim().isNotEmpty() &&
            '\r' !in sessionCookie &&
            '\n' !in sessionCookie &&
            Regex("""(?:^|;\s*)JSESSIONID=[^;\s]+""", RegexOption.IGNORE_CASE)
                .containsMatchIn(sessionCookie) &&
            !Regex("""(?:CASTGC|ticket|verify)=[^;\s]+""", RegexOption.IGNORE_CASE)
                .containsMatchIn(sessionCookie)
        if (!cookieOk || yearCode.isBlank() || semesterCode.isBlank() || semesterWeeks < 1) {
            throw IllegalArgumentException("Invalid native session metadata.")
        }
        if (semesterStart.dayOfWeek != DayOfWeek.MONDAY) {
            throw IllegalArgumentException("semesterStart must be Monday.")
        }
        this.sessionCookie = sessionCookie
        this.yearCode = yearCode
        this.semesterCode = semesterCode
        this.semesterStart = semesterStart
        this.semesterWeeks = semesterWeeks
        this._termLabel = termLabel
    }

    override val referenceDate: LocalDate
        get() = LocalDate.now()

    override val termLabel: String
        get() = _termLabel ?: "尚未登录教务系统"

    override val referenceWeek: Int
        get() {
            val start = semesterStart ?: return 1
            val weeks = semesterWeeks ?: 1
            val raw = ((referenceDate.toEpochDay() - start.toEpochDay()) / 7).toInt() + 1
            return raw.coerceIn(1, weeks)
        }

    override val weekCount: Int
        get() = semesterWeeks ?: 18

    override suspend fun fetchWeek(week: Int): TimetableWeek {
        val cached = initialWeek
        if (cached != null && week == referenceWeek) {
            initialWeek = null
            return cached
        }
        val cookie = sessionCookie
        val year = yearCode
        val semester = semesterCode
        val start = semesterStart
        if (cookie == null || year == null || semester == null || start == null) {
            throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        }
        val result = api.fetchWeek(
            week = week,
            sessionCookie = cookie,
            yearCode = year,
            semesterCode = semester,
        )
        return TimetableWeek(
            monday = shiftDate(start, (week - 1) * 7),
            lessonsByDay = result.lessonsByDay,
            studentName = result.studentName,
            className = result.className,
            termLabel = result.termLabel ?: termLabel,
            weekdays = result.weekdays,
        )
    }

    override suspend fun fetchNotices(page: Int, pageSize: Int): NoticePage {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return noticeApi.fetchNotices(
            sessionCookie = cookie,
            page = page,
            pageSize = pageSize,
        )
    }

    override suspend fun fetchGrades(previousYear: Boolean): GradePage {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        val year = yearCode
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        val semester = semesterCode
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return gradeApi.fetchGrades(
            sessionCookie = cookie,
            yearCode = year,
            semesterCode = semester,
            previousYear = previousYear,
        )
    }

    override suspend fun fetchExams(previousYear: Boolean): ExamPage {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        val year = yearCode
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        val semester = semesterCode
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return examApi.fetchExams(
            sessionCookie = cookie,
            yearCode = year,
            semesterCode = semester,
            previousYear = previousYear,
        )
    }

    override suspend fun fetchEmptyRooms(query: EmptyRoomQuery): EmptyRoomPage {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        val year = yearCode
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        val semester = semesterCode
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return emptyRoomApi.fetchEmptyRooms(
            sessionCookie = cookie,
            yearCode = year,
            semesterCode = semester,
            query = query,
        )
    }

    override suspend fun fetchEvalPage(): EvalPage {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return evalApi.fetchPage(sessionCookie = cookie)
    }

    override suspend fun fetchEvalForm(course: EvalCourse): EvalForm {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return evalApi.fetchForm(sessionCookie = cookie, course = course)
    }

    override suspend fun saveEval(
        form: EvalForm,
        answers: Map<String, String>,
        comment: String,
    ): String {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return evalApi.save(
            sessionCookie = cookie,
            form = form,
            answers = answers,
            comment = comment,
        )
    }

    override suspend fun submitEval(
        form: EvalForm,
        answers: Map<String, String>,
        comment: String,
    ): String {
        val cookie = sessionCookie
            ?: throw AuthException("尚未登录教务系统，请使用校园账号重新登录。")
        return evalApi.submit(
            sessionCookie = cookie,
            form = form,
            answers = answers,
            comment = comment,
        )
    }

    fun clear() {
        sessionStore.clearSession()
        sessionCookie = null
        initialWeek = null
        yearCode = null
        semesterCode = null
        semesterStart = null
        semesterWeeks = null
        _termLabel = null
    }

    fun dispose() {
        sessionCookie = null
        initialWeek = null
        yearCode = null
        semesterCode = null
        semesterStart = null
        semesterWeeks = null
        _termLabel = null
        authService.close()
        api.close()
        noticeApi.close()
        gradeApi.close()
        examApi.close()
        emptyRoomApi.close()
        evalApi.close()
    }
}
