from pathlib import Path

path = Path(
    r"D:/Agent_develop/Hzuu/app/src/main/kotlin/com/hzuu/hzu_timetable/data/auth/CampusAuthService.kt"
)
text = path.read_text(encoding="utf-8")
nl = "\r\n" if "\r\n" in text[:400] else "\n"
t = text.replace("\r\n", "\n")

start = t.find("            // HAR: login?skip=skip&service=<nested>")
end = t.find("            val form = parseLoginForm(page)")
if start < 0 or end < 0:
    raise SystemExit(f"markers not found start={start} end={end}")

new = '''            // 新登录.har：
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
                    .replace(Regex("\\\\s+"), " ")
                    .take(180)
                throw AuthException("获取 CAS 登录页失败（${response.code}）：$snippet")
            }
            val page = response.body?.string().orEmpty()
            response.close()
'''

# fix double-escaped regex in new block - should be \s in Kotlin source as "\\s+"
new = new.replace('Regex("\\\\s+")', 'Regex("\\s+")')

t = t[:start] + new + t[end:]

# Remove later duplicate val casHost
# After our insert there will be two: one in bootstrap, one after POST
first = t.find("val casHost = URI(LOGIN_URI).host")
second = t.find("val casHost = URI(LOGIN_URI).host", first + 1)
if second > 0:
    t = t[:second] + t[second:].replace(
        "val casHost = URI(LOGIN_URI).host\n",
        "",
        1,
    )
    print("removed duplicate casHost")

# browserHeaders accept-language / accept
old_h = '''        private fun browserHeaders() = mapOf(
            "User-Agent" to HttpClients.BROWSER_UA,
            "Accept" to "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
            "Accept-Language" to "zh-CN,zh;q=0.9,en;q=0.8",
        )'''
new_h = '''        private fun browserHeaders() = mapOf(
            "User-Agent" to HttpClients.BROWSER_UA,
            "Accept" to "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8",
            "Accept-Language" to "zh-CN,zh;q=0.9",
        )'''
if old_h in t:
    t = t.replace(old_h, new_h)
    print("headers updated")
else:
    print("headers block not exact; leave as-is")

path.write_text(t.replace("\n", nl), encoding="utf-8")
print("OK")
