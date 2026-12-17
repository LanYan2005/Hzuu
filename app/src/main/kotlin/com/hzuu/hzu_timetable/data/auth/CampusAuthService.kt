package com.hzuu.hzu_timetable.data.auth

import android.content.Context
import android.util.Log
import com.hzuu.hzu_timetable.data.api.TimetableParser
import com.hzuu.hzu_timetable.data.crypto.CasPasswordEncryptor
import com.hzuu.hzu_timetable.data.model.AuthException
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.data.net.CookieSupport
import com.hzuu.hzu_timetable.data.net.HttpClients
import com.hzuu.hzu_timetable.data.net.SemiPathHttp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.FormBody
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import org.json.JSONObject
import java.net.URI
import java.time.LocalDate
import java.util.concurrent.TimeUnit

/**
 * CAS 登录与教务票据交换，流程对齐 HAR / Flutter [CampusAuthService]。
 */
class CampusAuthService(
    private val appContext: Context,
    private val apiBaseUri: String = DEFAULT_TEACHING_ORIGIN,
    client: OkHttpClient? = null,
) {
    private var client: OkHttpClient = client ?: HttpClients.createIpv4Client()
    private var closed = false
    private var sessionCookie: String? = null
    private var yearCode: String? = null
    private var semesterCode: String? = null
    private var initialWeek: TimetableWeek? = null

    fun sessionCookie(): String? = sessionCookie
    fun yearCode(): String? = yearCode
    fun semesterCode(): String? = semesterCode
    fun initialWeek(): TimetableWeek? = initialWeek
    fun isAuthenticated(): Boolean = sessionCookie != null

    init {
        val uri = URI(apiBaseUri)
        require(uri.scheme == "http" && uri.host == TEACHING_HOST) {
            "Expected the captured HTTP teaching-system origin."
        }
    }

    fun close() {
        if (closed) return
        closed = true
        sessionCookie = null
        client.dispatcher.executorService.shutdown()
        client.connectionPool.evictAll()
    }

    fun clearSession() {
        sessionCookie = null
        yearCode = null
        semesterCode = null
        initialWeek = null
    }

    suspend fun signIn(
        account: String,
        password: String,
        captcha: String = "",
    ) = withContext(Dispatchers.IO) {
        if (closed) throw AuthException("登录服务已关闭，请重启应用。")
        if (account.trim().isEmpty() || password.isEmpty()) {
            throw AuthException("请输入校园账号和密码。")
        }
        clearSession()

        val jar = linkedMapOf<String, String>()
        try {
            // 新登录.har：
            // 1) 先打开 login?service=教务sso&sessionid=
            // 2) 在 authserver 内跟随（可能经 weixinQYLogin）
            // 3) 一旦跳出到 open.weixin.qq.com，改打开 skip=skip + 嵌套 service 登录页
            // 4) UA 使用桌面 Chrome（与 HAR 一致）
            val innerService = "http://$TEACHING_HOST/sso/jziotlogin"
            val nestedService =
                "$LOGIN_URI?service=${java.net.URLEncoder.encode(innerService, "UTF-8")}"
            val skipLoginUri = URI(
                "$LOGIN_URI?skip=skip&service=${java.net.URLEncoder.encode(nestedService, "UTF-8")}",
            )
            jar.putIfAbsent(
                "org.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE",
                "zh_CN",
            )
            var responseUri = URI(
                "$LOGIN_URI?service=${java.net.URLEncoder.encode(innerService, "UTF-8")}&sessionid=",
            )
            var response = send(
                Request.Builder()
                    .url(responseUri.toString())
                    .get()
                    .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }
                    .build(),
                jar,
            )
            Log.d(TAG, "CAS seed GET $responseUri -> ${response.code}")
            val casHost = URI(LOGIN_URI).host
            for (hop in 0 until 6) {
                if (!isRedirect(response.code)) break
                val next = resolveLocation(responseUri, response)
                response.close()
                Log.d(TAG, "CAS seed hop $hop -> ${next.scheme}://${next.host}${next.path}")
                if (next.host != casHost) {
                    // 新 HAR：微信跳转后最终落到 skip 登录页；App 不完成微信 OAuth。
                    responseUri = skipLoginUri
                    response = send(
                        Request.Builder()
                            .url(responseUri.toString())
                            .get()
                            .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }
                            .build(),
                        jar,
                    )
                    Log.d(TAG, "CAS skip GET $responseUri -> ${response.code}")
                    break
                }
                responseUri = next
                response = send(
                    Request.Builder()
                        .url(responseUri.toString())
                        .get()
                        .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }
                        .build(),
                    jar,
                )
            }
            if (response.code != 200) {
                response.close()
                responseUri = skipLoginUri
                response = send(
                    Request.Builder()
                        .url(responseUri.toString())
                        .get()
                        .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }
                        .build(),
                    jar,
                )
                Log.d(TAG, "CAS skip fallback GET -> ${response.code}")
            }
            if (response.code != 200) {
                val snippet = response.body?.string().orEmpty()
                    .replace(Regex("\\s+"), " ")
                    .take(180)
                throw AuthException("获取 CAS 登录页失败（${response.code}）：$snippet")
            }
            val page = response.body?.string().orEmpty()
            response.close()
            val form = parseLoginForm(page)
            Log.i(TAG, "CAS form ok switch=${form.captchaSwitch} jar=${jar.keys.joinToString(",")}")
            val captchaRequired = requiresCaptcha(responseUri, account.trim(), jar)
            // HAR 成功样本：captchaSwitch=2 仅表示验证码类型是滑块；真正是否需要看 isNeed。
            // 成功登录的 POST 仍带 captcha=（空字符串），不在客户端预拦截滑块。
            // 若学校确实要求验证码，CAS POST 会非 302，再给出明确错误。
            if (captchaRequired) {
                Log.w(
                    TAG,
                    "checkNeedCaptcha isNeed=true switch=${form.captchaSwitch}; continue with empty captcha per HAR",
                )
            }

            val encryptedPassword = CasPasswordEncryptor.encrypt(password, form.passwordSalt)
            // HAR POST target keeps nested service query (not bare /authserver/login).
            val postUrl =
                "$LOGIN_URI?service=${java.net.URLEncoder.encode(nestedService, "UTF-8")}"
            val postUri = URI(postUrl)
            val formBodyBuilder = FormBody.Builder()
                .add("_eventId", form.eventId)
                .add("cllt", form.loginType)
                .add("dllt", form.loginMode)
                .add("execution", form.execution)
                .add("lt", form.lt)
                .add("username", account.trim())
                .add("password", encryptedPassword)
                // HAR always sends captcha= even when empty.
                .add("captcha", captcha.trim())

            response = send(
                Request.Builder()
                    .url(postUri.toString())
                    .post(formBodyBuilder.build())
                    .header("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8")
                    .header("Content-Type", "application/x-www-form-urlencoded")
                    .header("Origin", "${responseUri.scheme}://${responseUri.host}")
                    .header("Referer", responseUri.toString())
                    .build(),
                jar,
            )
            Log.d(TAG, "CAS POST -> ${response.code}")
            if (!isRedirect(response.code)) {
                throw AuthException(
                    "CAS 拒绝了登录请求（HTTP ${response.code}）；可能是账号密码不匹配，或本次登录需要验证码。",
                )
            }

            var next = resolveLocation(postUri, response)
            response.close()
                        if (next.scheme == "https" && next.host == casHost) {
                responseUri = next
                response = send(
                    Request.Builder()
                        .url(responseUri.toString())
                        .get()
                        .header("Accept", "text/html")
                        .build(),
                    jar,
                )
                if (!isRedirect(response.code)) {
                    throw AuthException("CAS 票据校验未返回跳转（HTTP ${response.code}）。")
                }
                next = resolveLocation(responseUri, response)
                response.close()
            }
            if (next.scheme != "http" || next.host != TEACHING_HOST) {
                throw AuthException(
                    "CAS 票据跳转目标不匹配（${next.scheme}://${next.host}${next.path}；" +
                        "query keys: ${queryKeysSafe(next)}）。",
                )
            }

            // SSO bridge：CAS cookie 与教务 cookie 分开；只带 JSESSIONID+route。
            client = HttpClients.createPlainClient()
            val schoolJar = linkedMapOf<String, String>()
            responseUri = captureJsessionId(next, schoolJar)
            val ssoClient = HttpClients.createPlainClient()
            try {
                for (hop in 0 until 8) {
                    responseUri = captureJsessionId(responseUri, schoolJar)
                    val hopJar = linkedMapOf<String, String>().apply {
                        schoolJar["JSESSIONID"]?.let { put("JSESSIONID", it) }
                        schoolJar["route"]?.let { put("route", it) }
                    }
                    val referer = if (hop == 0) {
                        "https://authserver.hzxy.edu.cn/authserver/login"
                    } else {
                        "http://jwglxt.hzxy.edu.cn/sso/jziotlogin"
                    }
                    response = teachingGet(responseUri, hopJar, referer, ssoClient)
                    CookieSupport.absorb(response, schoolJar)
                    if (!isRedirect(response.code)) {
                        Log.d(TAG, "SSO hop $hop final status=${response.code}")
                        response.close()
                        break
                    }
                    val location = response.header("Location")
                    response.close()
                    if (location.isNullOrEmpty()) break
                    next = try {
                        captureJsessionId(responseUri.resolve(location.trim()), schoolJar)
                    } catch (_: Exception) {
                        throw AuthException("教务重定向地址无法解析（hop $hop）。")
                    }
                    if (next.host == "authserver.hzxy.edu.cn") {
                        throw AuthException("教务 SSO 未建立会话，又跳回了统一认证（请重试）。")
                    }
                    if (next.host != TEACHING_HOST || next.scheme != "http") {
                        throw AuthException(
                            "教务系统重定向离开 HTTP 教务主机（${next.scheme}://${next.host}${next.path}）。",
                        )
                    }
                    responseUri = next
                }
            } finally {
                ssoClient.dispatcher.executorService.shutdown()
                ssoClient.connectionPool.evictAll()
            }

            val cookie = CookieSupport.cookieHeader(schoolJar)
            if (!schoolJar.containsKey("JSESSIONID") ||
                !responseUri.path.contains("/jwglxt/xtgl/index_initMenu.html")
            ) {
                throw AuthException("CAS 登录已返回，但教务系统未建立有效 JSESSIONID。")
            }

            val timetableRequest = Request.Builder()
                .url("$apiBaseUri/jwglxt/kbcx/xskbcx_cxXsgrkb.html?gnmkdm=N253508")
                .post(
                    FormBody.Builder()
                        .add("kclbdm", "")
                        .add("kclxdm", "")
                        .add("kzlx", "ck")
                        .add("xnm", "2026")
                        .add("xqm", "3")
                        .add("xsdm", "")
                        .build(),
                )
                .header("Accept", "application/json, text/javascript, */*; q=0.01")
                .header("Content-Type", "application/x-www-form-urlencoded; charset=UTF-8")
                .header("X-Requested-With", "XMLHttpRequest")
                .header("Cookie", cookie)
                .header("Referer", "$apiBaseUri/jwglxt/kbcx/xskbcx_cxXsgrkb.html?gnmkdm=N253508")
                .build()
            response = client.newCall(timetableRequest).execute()
            response.use { resp ->
                val bodyBytes = resp.body?.bytes() ?: ByteArray(0)
                if (resp.code != 200 || !looksLikeJson(resp.header("Content-Type"), bodyBytes)) {
                    throw AuthException("教务会话已建立，但课表接口未返回 JSON，请重新登录。")
                }
                val decoded = try {
                    JSONObject(String(bodyBytes, Charsets.UTF_8))
                } catch (_: Exception) {
                    throw AuthException("课表响应缺少 kbList，暂不能确认真实课表会话。")
                }
                if (decoded.optJSONArray("kbList") == null) {
                    throw AuthException("课表响应缺少 kbList，暂不能确认真实课表会话。")
                }
                val semesterMonday = LocalDate.of(2026, 9, 7)
                val currentWeek = (
                    ((LocalDate.now().toEpochDay() - semesterMonday.toEpochDay()) / 7).toInt() + 1
                ).coerceIn(1, 18)
                initialWeek = TimetableParser().parse(decoded, semesterMonday, currentWeek)
                sessionCookie = cookie
                yearCode = "2026"
                semesterCode = "3"
            }
        } catch (e: AuthException) {
            throw e
        } catch (e: java.net.SocketTimeoutException) {
            clearSession()
            throw AuthException("校园登录请求超时，请检查网络后重试。")
        } catch (e: org.json.JSONException) {
            clearSession()
            throw AuthException("学校认证响应格式异常。")
        } catch (e: Exception) {
            clearSession()
            Log.e(TAG, "login failed", e)
            throw AuthException("校园登录流程失败，请检查网络或验证码后重试。")
        }
    }

    private fun teachingGet(
        uri: URI,
        jar: Map<String, String>,
        referer: String,
        httpClient: OkHttpClient,
    ): Response {
        val headers = linkedMapOf(
            "User-Agent" to HttpClients.BROWSER_UA,
            "Accept" to "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
            "Accept-Language" to "zh-CN,zh;q=0.9,en;q=0.8",
            "Connection" to "close",
            "Referer" to referer,
        )
        if (jar.isNotEmpty()) headers["Cookie"] = CookieSupport.cookieHeader(jar)
        val hasSemi = uri.path.lowercase().contains(";jsessionid=")
        if (hasSemi) {
            Log.d(TAG, "SSO using system curl for ;jsessionid= hop")
            return SemiPathHttp.get(appContext, uri.toString(), headers)
        }
        val request = Request.Builder()
            .url(uri.toString())
            .get()
            .apply { headers.forEach { (k, v) -> header(k, v) } }
            .build()
        return httpClient.newCall(request).execute()
    }

    private fun send(request: Request, jar: MutableMap<String, String>): Response {
        val builder = request.newBuilder().header("Connection", "close")
        browserHeaders().forEach { (k, v) ->
            if (request.header(k) == null) builder.header(k, v)
        }
        if (jar.isNotEmpty()) builder.header("Cookie", CookieSupport.cookieHeader(jar))
        val response = client.newCall(builder.build()).execute()
        CookieSupport.absorb(response, jar)
        return response
    }

    private fun requiresCaptcha(
        loginPage: URI,
        account: String,
        jar: MutableMap<String, String>,
    ): Boolean {
        // 无 CAS 会话 Cookie 时，学校侧常对手机出口 IP 直接返回 isNeed=true；
        // 带上登录页下发的 JSESSIONID/route 后通常为 false。
        Log.i(TAG, "captcha check jar keys=${jar.keys.joinToString(",")}")
        val checkUrl = loginPage
            .resolve("/authserver/checkNeedCaptcha.htl")
            .toString()
            .substringBefore('?') +
            "?username=${java.net.URLEncoder.encode(account, "UTF-8")}" +
            "&_=${System.currentTimeMillis()}"
        val response = send(
            Request.Builder()
                .url(checkUrl)
                .get()
                .header("Accept", "application/json, text/javascript, */*; q=0.01")
                .header("X-Requested-With", "XMLHttpRequest")
                .header("Referer", loginPage.toString())
                .build(),
            jar,
        )
        response.use { resp ->
            if (resp.code != 200) throw AuthException("检查验证码状态失败，请稍后重试。")
            val raw = resp.body?.string().orEmpty()
            val decoded = try {
                JSONObject(raw)
            } catch (_: Exception) {
                throw AuthException("学校验证码状态响应格式异常。")
            }
            val need = when (val value = decoded.opt("isNeed")) {
                null, JSONObject.NULL -> false
                is Boolean -> value
                is Number -> value.toInt() != 0
                else -> value.toString().equals("true", ignoreCase = true)
            }
            Log.i(TAG, "checkNeedCaptcha isNeed=$need")
            return need
        }
    }

    private data class CasForm(
        val execution: String,
        val eventId: String,
        val loginType: String,
        val loginMode: String,
        val lt: String,
        val passwordSalt: String,
        val captchaSwitch: String,
    )

    companion object {
        private const val TAG = "HzUU"
        const val LOGIN_URI = "https://authserver.hzxy.edu.cn/authserver/login"
        const val TEACHING_HOST = "jwglxt.hzxy.edu.cn"
        const val DEFAULT_TEACHING_ORIGIN = "http://jwglxt.hzxy.edu.cn"

        private fun browserHeaders() = mapOf(
            "User-Agent" to HttpClients.BROWSER_UA,
            "Accept" to "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8",
            "Accept-Language" to "zh-CN,zh;q=0.9",
        )

        private fun isRedirect(status: Int) = status in 300..399

        private fun resolveLocation(current: URI, response: Response): URI {
            val location = response.header("Location")
            if (location.isNullOrEmpty()) {
                throw AuthException("登录响应缺少 Location 重定向地址。")
            }
            return current.resolve(location.trim())
        }

        private fun captureJsessionId(uri: URI, jar: MutableMap<String, String>): URI {
            val re = Regex(";jsessionid=([^;/?#]*)", RegexOption.IGNORE_CASE)
            val match = re.find(uri.toString()) ?: re.find(uri.path)
            if (match != null) {
                val token = match.groupValues.getOrNull(1).orEmpty()
                if (token.isNotEmpty()) jar["JSESSIONID"] = token
            }
            return uri
        }

        private fun queryKeysSafe(uri: URI): String {
            val raw = uri.query ?: return ""
            return raw.split('&')
                .filter { it.isNotEmpty() }
                .map { it.substringBefore('=') }
                .sorted()
                .joinToString(",")
        }

        private fun looksLikeJson(contentType: String?, body: ByteArray): Boolean {
            if (contentType?.lowercase()?.contains("json") == true) return true
            val prefix = String(body.take(64).toByteArray(), Charsets.UTF_8).trimStart()
            return prefix.startsWith("{") || prefix.startsWith("[")
        }

        private fun decodeHtml(value: String): String = value
            .replace("&amp;", "&")
            .replace("&quot;", "\"")
            .replace("&#39;", "'")
            .replace("&lt;", "<")
            .replace("&gt;", ">")

        private fun parseLoginForm(html: String): CasForm {
            fun input(name: String): String? {
                val escaped = Regex.escape(name)
                val tag = Regex(
                    """<input\b(?=[^>]*(?:name|id)=(["'])$escaped\1)[^>]*>""",
                    RegexOption.IGNORE_CASE,
                ).find(html)?.value ?: return null
                val value = Regex(
                    """\bvalue\s*=\s*(['"])(.*?)\1""",
                    RegexOption.IGNORE_CASE,
                ).find(tag)?.groupValues?.getOrNull(2)
                return if (value == null) "" else decodeHtml(value)
            }

            val execution = input("execution")
            if (execution.isNullOrEmpty()) {
                throw AuthException("CAS 登录页缺少 execution 动态参数。")
            }
            val salt = input("pwdEncryptSalt") ?: input("encryptSalt") ?: ""
            val switchMatch = Regex(
                """captchaSwitch\s*=\s*["']?(\d+)""",
                RegexOption.IGNORE_CASE,
            ).find(html)
            return CasForm(
                execution = execution,
                eventId = formValue(html, "_eventId", prefer = "submit"),
                loginType = "userNameLogin",
                loginMode = formValue(html, "dllt", prefer = "generalLogin"),
                lt = formValue(html, "lt", prefer = ""),
                passwordSalt = salt,
                captchaSwitch = switchMatch?.groupValues?.getOrNull(1) ?: "1",
            )
        }

        private fun formValue(html: String, name: String, prefer: String): String {
            val tags = Regex("""<input\b[^>]*>""", RegexOption.IGNORE_CASE)
                .findAll(html)
                .map { it.value }
            for (tag in tags) {
                val attrs = Regex(
                    """(?:name|id)\s*=\s*(['"])(.*?)\1""",
                    RegexOption.IGNORE_CASE,
                ).findAll(tag)
                if (attrs.none { it.groupValues.getOrNull(2).orEmpty().equals(name, ignoreCase = true) }) {
                    continue
                }
                val value = Regex(
                    """\bvalue\s*=\s*(['"])(.*?)\1""",
                    RegexOption.IGNORE_CASE,
                ).find(tag)?.groupValues?.getOrNull(2)
                if (!value.isNullOrEmpty()) return decodeHtml(value)
            }
            return prefer
        }
    }
}
