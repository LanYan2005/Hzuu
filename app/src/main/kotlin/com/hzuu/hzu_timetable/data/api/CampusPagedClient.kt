package com.hzuu.hzu_timetable.data.api

import com.hzuu.hzu_timetable.data.auth.CampusAuthService
import com.hzuu.hzu_timetable.data.model.AuthException
import com.hzuu.hzu_timetable.data.net.HttpClients
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.FormBody
import okhttp3.OkHttpClient
import okhttp3.Request
import org.json.JSONArray
import org.json.JSONObject

/**
 * 正方教务通用分页 POST（通知 / 成绩 / 考试 / 空教室共用壳）。
 */
class CampusPagedClient(
    private val baseUri: String = CampusAuthService.DEFAULT_TEACHING_ORIGIN,
    client: OkHttpClient? = null,
) {
    private var client: OkHttpClient = client ?: HttpClients.createIpv4Client()
    private var closed = false

    init {
        val host = java.net.URI(baseUri).host
        val scheme = java.net.URI(baseUri).scheme
        require(scheme == "http" && host == CampusAuthService.TEACHING_HOST) {
            "Expected the HAR-confirmed HTTP teaching-system origin."
        }
    }

    suspend fun postPage(
        pathAndQuery: String,
        sessionCookie: String,
        form: Map<String, String>,
        serviceLabel: String,
    ): JSONObject = withContext(Dispatchers.IO) {
        val bodyBytes = postFormBytes(
            pathAndQuery = pathAndQuery,
            sessionCookie = sessionCookie,
            form = form,
            serviceLabel = serviceLabel,
            accept = "application/json, text/javascript, */*; q=0.01",
        )
        if (!looksLikeJson(null, bodyBytes)) {
            throw AuthException("$serviceLabel 返回非 JSON 页面，请确认登录状态。")
        }
        try {
            JSONObject(String(bodyBytes, Charsets.UTF_8))
        } catch (_: Exception) {
            throw AuthException("$serviceLabel 数据格式异常，请稍后重试。")
        }
    }

    /**
     * 通用表单 POST，返回原始响应体（评教 HTML / 纯文本成功语等）。
     */
    suspend fun postFormRaw(
        pathAndQuery: String,
        sessionCookie: String,
        form: Map<String, String>,
        serviceLabel: String,
        accept: String = "*/*",
    ): String = withContext(Dispatchers.IO) {
        val bodyBytes = postFormBytes(
            pathAndQuery = pathAndQuery,
            sessionCookie = sessionCookie,
            form = form,
            serviceLabel = serviceLabel,
            accept = accept,
        )
        String(bodyBytes, Charsets.UTF_8)
    }

    private fun postFormBytes(
        pathAndQuery: String,
        sessionCookie: String,
        form: Map<String, String>,
        serviceLabel: String,
        accept: String,
    ): ByteArray {
        if (sessionCookie.trim().isEmpty()) {
            throw AuthException("登录会话已过期，请重新登录。")
        }
        val url = if (pathAndQuery.startsWith("http")) {
            pathAndQuery
        } else {
            "$baseUri${if (pathAndQuery.startsWith("/")) pathAndQuery else "/$pathAndQuery"}"
        }
        val host = java.net.URI(url).host
        if (host != CampusAuthService.TEACHING_HOST) {
            throw AuthException("$serviceLabel 主机不在已确认的教务服务范围内。")
        }

        val body = FormBody.Builder().also { b ->
            form.forEach { (k, v) -> b.add(k, v) }
        }.build()
        val request = Request.Builder()
            .url(HttpClients.parseRequestUrl(url))
            .post(body)
            .header("Accept", accept)
            .header("Content-Type", "application/x-www-form-urlencoded; charset=UTF-8")
            .header("X-Requested-With", "XMLHttpRequest")
            .header("Cookie", sessionCookie)
            .header("Referer", "$baseUri/jwglxt/")
            .build()

        val response = try {
            client.newCall(request).execute()
        } catch (_: Exception) {
            throw AuthException("获取$serviceLabel 失败，请检查网络后重试。")
        }

        return response.use { resp ->
            when (resp.code) {
                401, 403, 302 ->
                    throw AuthException("登录状态已失效，请重新登录后再查看$serviceLabel。")
            }
            if (resp.code != 200) {
                throw AuthException("$serviceLabel 服务暂时不可用（${resp.code}）。")
            }
            resp.body?.bytes() ?: ByteArray(0)
        }
    }

    fun close() {
        if (closed) return
        closed = true
        client.dispatcher.executorService.shutdown()
        client.connectionPool.evictAll()
    }

    companion object {
        fun looksLikeJson(contentType: String?, body: ByteArray): Boolean {
            if (contentType?.lowercase()?.contains("json") == true) return true
            val prefix = String(body.take(64).toByteArray(), Charsets.UTF_8).trimStart()
            return prefix.startsWith("{") || prefix.startsWith("[")
        }

        fun pagingForm(
            page: Int = 1,
            pageSize: Int = 15,
            sortName: String = " ",
            sortOrder: String = "desc",
            time: Int = 0,
            extra: Map<String, String> = emptyMap(),
        ): Map<String, String> = buildMap {
            put("_search", "false")
            put("nd", System.currentTimeMillis().toString())
            put("queryModel.showCount", pageSize.toString())
            put("queryModel.currentPage", page.coerceAtLeast(1).toString())
            put("queryModel.sortName", sortName)
            put("queryModel.sortOrder", sortOrder)
            put("time", time.toString())
            putAll(extra)
        }

        fun itemsOf(json: JSONObject): JSONArray =
            json.optJSONArray("items") ?: JSONArray()

        fun totalOf(json: JSONObject): Int =
            json.optInt("totalResult", itemsOf(json).length())
    }
}
