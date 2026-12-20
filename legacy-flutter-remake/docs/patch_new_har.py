from pathlib import Path
import re

# 1) Desktop UA from 新登录.har
http_clients = Path(
    r"D:/Agent_develop/Hzuu/app/src/main/kotlin/com/hzuu/hzu_timetable/data/net/HttpClients.kt"
)
ht = http_clients.read_text(encoding="utf-8")
ht2, n = re.subn(
    r'const val BROWSER_UA =\s*"Mozilla/5\.0 \(Linux; Android 13; Pixel 7\) AppleWebKit/537\.36 " \+\s*'
    r'"\(KHTML, like Gecko\) Chrome/120\.0\.0\.0 Mobile Safari/537\.36"',
    'const val BROWSER_UA =\n'
    '        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 " +\n'
    '            "(KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36 NetType/"',
    ht,
    count=1,
)
if n != 1:
    raise SystemExit(f"UA replace failed n={n}")
http_clients.write_text(ht2, encoding="utf-8")
print("UA updated")

# 2) Auth bootstrap aligned with 新登录.har
auth = Path(
    r"D:/Agent_develop/Hzuu/app/src/main/kotlin/com/hzuu/hzu_timetable/data/auth/CampusAuthService.kt"
)
t = auth.read_text(encoding="utf-8").replace("\r\n", "\n")

old = '''            // HAR: login?skip=skip&service=<nested>, where nested =
            // https://authserver.../authserver/login?service=http://jwglxt.../sso/jziotlogin
            val innerService = "http://$TEACHING_HOST/sso/jziotlogin"
            val nestedService =
                "$LOGIN_URI?service=${java.net.URLEncoder.encode(innerService, "UTF-8")}"
            var responseUri = URI(
                "$LOGIN_URI?skip=skip&service=${java.net.URLEncoder.encode(nestedService, "UTF-8")}"
            )
            // HAR browser also carries locale cookie before checkNeedCaptcha.
            jar.putIfAbsent(
                "org.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE",
                "zh_CN",
            )
            var response = send(
                Request.Builder()
                    .url(responseUri.toString())
                    .get()
                    .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }
                    .build(),
                jar,
            )
            Log.d(TAG, "CAS GET $responseUri -> ${response.code}")
            if (isRedirect(response.code)) {
                val next = resolveLocation(responseUri, response)
                if (next.scheme != "https" || next.host != URI(LOGIN_URI).host) {
                    throw AuthException("CAS 登录页跳转不符合 HAR 流程。")
                }
                responseUri = next
                response.close()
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
                val snippet = response.body?.string().orEmpty()
                    .replace(Regex("\\\\s+"), " ")
                    .take(180)
                throw AuthException("获取 CAS 登录页失败（${response.code}）：$snippet")
            }
            val page = response.body?.string().orEmpty()
            response.close()
'''

# Fix the regex escape - use actual content from file
old = '''            // HAR: login?skip=skip&service=<nested>, where nested =
            // https://authserver.../authserver/login?service=http://jwglxt.../sso/jziotlogin
            val innerService = "http://$TEACHING_HOST/sso/jziotlogin"
            val nestedService =
                "$LOGIN_URI?service=${java.net.URLEncoder.encode(innerService, "UTF-8")}"
            var responseUri = URI(
                "$LOGIN_URI?skip=skip&service=${java.net.URLEncoder.encode(nestedService, "UTF-8")}"
            )
            // HAR browser also carries locale cookie before checkNeedCaptcha.
            jar.putIfAbsent(
                "org.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE",
                "zh_CN",
            )
            var response = send(
                Request.Builder()
                    .url(responseUri.toString())
                    .get()
                    .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }
                    .build(),
                jar,
            )
            Log.d(TAG, "CAS GET $responseUri -> ${response.code}")
            if (isRedirect(response.code)) {
                val next = resolveLocation(responseUri, response)
                if (next.scheme != "https" || next.host != URI(LOGIN_URI).host) {
                    throw AuthException("CAS 登录页跳转不符合 HAR 流程。")
                }
                responseUri = next
                response.close()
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
                val snippet = response.body?.string().orEmpty()
                    .replace(Regex("\\s+"), " ")
                    .take(180)
                throw AuthException("获取 CAS 登录页失败（${response.code}）：$snippet")
            }
            val page = response.body?.string().orEmpty()
            response.close()
'''

new = '''            // 新登录.har：
            // 1) 先打开 login?service=教务sso&sessionid=
            // 2) 在 authserver 内跟随（可能经 weixinQYLogin）
            // 3) 一旦跳出到 open.weixin.qq.com，改打开 skip=skip + 嵌套 service 登录页
            // 4) 桌面 Chrome UA（与 HAR 一致），不要用 Mobile UA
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
                // 兜底再拉一次 skip 页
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
            }
            if (response.code != 200) {
                val snippet = response.body?.string().orEmpty()
                    .replace(Regex("\\s+"), " ")
                    .take(180)
                throw AuthException("获取 CAS 登录页失败（${response.code}）：$snippet")
            }
            val page = response.body?.string().orEmpty()
            response.close()
'''

if old not in t:
    i = t.find("// HAR: login?skip=skip")
    print("OLD missing, nearby=", repr(t[i:i+200]) if i>=0 else "no")
    raise SystemExit("bootstrap block not found")

t = t.replace(old, new, 1)

# browserHeaders Accept closer to HAR document/ajax defaults
t2, n = re.subn(
    r'private fun browserHeaders\(\) = mapOf\(\n'
    r'            "User-Agent" to HttpClients\.BROWSER_UA,\n'
    r'            "Accept" to "text/html,application/xhtml\+xml,application/xml;q=0\.9,\*/\*;q=0\.8",\n'
    r'            "Accept-Language" to "zh-CN,zh;q=0\.9,en;q=0\.8",\n'
    r'        \)',
    'private fun browserHeaders() = mapOf(\n'
    '            "User-Agent" to HttpClients.BROWSER_UA,\n'
    '            "Accept" to "text/html,application/xhtml+xml,application/xml;q=0.9,'
    'image/avif,image/webp,image/apng,*/*;q=0.8",\n'
    '            "Accept-Language" to "zh-CN,zh;q=0.9",\n'
    '        )',
    t,
    count=1,
)
print("headers", n)
if n != 1:
    # still ok if bootstrap replaced
    t2 = t

# Fix duplicate casHost later in signIn - there is `val casHost = URI(LOGIN_URI).host` after POST
# Our new block already defines casHost in the try scope - the later one will conflict!
if t2.count("val casHost = URI(LOGIN_URI).host") > 1:
    # rename later occurrence to keep compile
    first = t2.find("val casHost = URI(LOGIN_URI).host")
    second = t2.find("val casHost = URI(LOGIN_URI).host", first + 1)
    if second > 0:
        t2 = t2[:second] + t2[second:].replace(
            "val casHost = URI(LOGIN_URI).host",
            "val postCasHost = URI(LOGIN_URI).host",
            1,
        )
        # usages of casHost after POST that meant the second one
        # Find the ticket exchange block and replace casHost with postCasHost carefully
        # Simpler: remove val and reuse outer casHost
        t2 = t2.replace(
            "val postCasHost = URI(LOGIN_URI).host\n            if (next.scheme == \"https\" && next.host == casHost)",
            "if (next.scheme == \"https\" && next.host == casHost)",
            1,
        )
        # If replacement pattern differs, try remove duplicate declaration only
        if "val postCasHost" in t2:
            t2 = t2.replace("val postCasHost = URI(LOGIN_URI).host\n            ", "", 1)
        print("deduped casHost")

auth.write_text(t2.replace("\n", "\r\n"), encoding="utf-8")
print("auth updated")
