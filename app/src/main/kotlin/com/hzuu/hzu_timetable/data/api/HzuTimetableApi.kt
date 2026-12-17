package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.auth.CampusAuthService
import com.hzuu.hzu_timetable.data.model.AuthException
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.data.model.shiftDate
import com.hzuu.hzu_timetable.data.net.HttpClients
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.FormBody
import okhttp3.OkHttpClient
import okhttp3.Request
import org.json.JSONObject
import java.time.LocalDate
class HzuTimetableApi(
    private val baseUri: String = CampusAuthService.DEFAULT_TEACHING_ORIGIN,
    client: OkHttpClient? = null,
    private val parser: TimetableParser = TimetableParser(),
) {
    private var client: OkHttpClient = client ?: HttpClients.createIpv4Client()
    private var closed = false

    val semesterMonday: LocalDate = LocalDate.of(2026, 9, 7)
    val semesterWeekCount: Int = 18

    init {
        val host = java.net.URI(baseUri).host
        val scheme = java.net.URI(baseUri).scheme
        require(scheme == "http" && host == CampusAuthService.TEACHING_HOST) {
            "Expected the HAR-confirmed HTTP teaching-system origin."
        }
    }

    suspend fun fetchWeek(
        week: Int,
        sessionCookie: String,
        yearCode: String,
        semesterCode: String,
        monday: LocalDate? = null,
    ): TimetableWeek = withContext(Dispatchers.IO) {
        if (week < 1 || week > semesterWeekCount) {
            throw AuthException("课表周次超出范围（1–$semesterWeekCount）。")
        }
        if (sessionCookie.trim().isEmpty()) {
            throw AuthException("登录会话已过期，请重新登录。")
        }
        val host = java.net.URI(baseUri).host
        if (host != CampusAuthService.TEACHING_HOST) {
            throw AuthException("课表 API 主机不在已确认的教务服务范围内。")
        }

        val url = "$baseUri/jwglxt/kbcx/xskbcx_cxXsgrkb.html?gnmkdm=N253508"
        val form = FormBody.Builder()
            .add("xnm", yearCode)
            .add("xqm", semesterCode)
            .add("kzlx", "ck")
            .add("xsdm", "")
            .add("kclbdm", "")
            .add("kclxdm", "")
            .build()
        val request = Request.Builder()
            .url(HttpClients.parseRequestUrl(url))
            .post(form)
            .header("Accept", "application/json, text/javascript, */*; q=0.01")
            .header("Content-Type", "application/x-www-form-urlencoded; charset=UTF-8")
            .header("X-Requested-With", "XMLHttpRequest")
            .header("Cookie", sessionCookie)
            .header("Referer", "$baseUri/jwglxt/")
            .build()

        val response = try {
            client.newCall(request).execute()
        } catch (_: Exception) {
            throw AuthException("获取课表失败，请检查网络后重试。")
        }

        response.use { resp ->
            when (resp.code) {
                401, 403, 302 ->
                    throw AuthException("登录状态已失效，请重新登录后再查看课表。")
            }
            if (resp.code != 200) {
                throw AuthException("课表服务暂时不可用（${resp.code}）。")
            }
            val bodyBytes = resp.body?.bytes() ?: ByteArray(0)
            if (!looksLikeJson(resp.header("Content-Type"), bodyBytes)) {
                throw AuthException("课表服务返回非 JSON 页面，请确认登录状态。")
            }
            val decoded = try {
                JSONObject(String(bodyBytes, Charsets.UTF_8))
            } catch (_: Exception) {
                throw AuthException("课表数据格式异常，请稍后重试。")
            }
            if (decoded.has("xsxx") && decoded.isNull("xsxx")) {
                throw AuthException("登录状态已失效，请重新登录后再查看课表。")
            }
            if (decoded.optJSONObject("xsxx") == null) {
                throw AuthException("课表响应未认证：缺少个人校园信息。")
            }
            val weekMonday = monday ?: shiftDate(semesterMonday, (week - 1) * 7)
            parser.parse(decoded, weekMonday, week)
        }
    }

    private fun looksLikeJson(contentType: String?, body: ByteArray): Boolean {
        if (contentType?.lowercase()?.contains("json") == true) return true
        val prefix = String(body.take(64).toByteArray(), Charsets.UTF_8)
            .trimStart()
        return prefix.startsWith("{") || prefix.startsWith("[")
    }

    fun close() {
        if (closed) return
        closed = true
        client.dispatcher.executorService.shutdown()
        client.connectionPool.evictAll()
    }
}
