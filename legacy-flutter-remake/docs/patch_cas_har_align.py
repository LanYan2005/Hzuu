# -*- coding: utf-8 -*-
from pathlib import Path

path = Path(r"D:\Agent_develop\Hzuu\app\src\main\kotlin\com\hzuu\hzu_timetable\data\auth\CampusAuthService.kt")
text = path.read_text(encoding="utf-8")
nl = "\r\n" if "\r\n" in text else "\n"

start = text.index('            val service = "http://$TEACHING_HOST/sso/jziotlogin"')
end = text.index("            val encryptedPassword = CasPasswordEncryptor.encrypt")

neu = nl.join(
    [
        "            // HAR: login?skip=skip&service=<nested>, where nested =",
        "            // https://authserver.../authserver/login?service=http://jwglxt.../sso/jziotlogin",
        '            val innerService = "http://$TEACHING_HOST/sso/jziotlogin"',
        "            val nestedService =",
        '                "$LOGIN_URI?service=${java.net.URLEncoder.encode(innerService, "UTF-8")}"',
        "            var responseUri = URI(",
        '                "$LOGIN_URI?skip=skip&service=${java.net.URLEncoder.encode(nestedService, "UTF-8")}"',
        "            )",
        "            // HAR browser also carries locale cookie before checkNeedCaptcha.",
        "            jar.putIfAbsent(",
        '                "org.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE",',
        '                "zh_CN",',
        "            )",
        "            var response = send(",
        "                Request.Builder()",
        "                    .url(responseUri.toString())",
        "                    .get()",
        "                    .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }",
        "                    .build(),",
        "                jar,",
        "            )",
        '            Log.d(TAG, "CAS GET $responseUri -> ${response.code}")',
        "            if (isRedirect(response.code)) {",
        "                val next = resolveLocation(responseUri, response)",
        '                if (next.scheme != "https" || next.host != URI(LOGIN_URI).host) {',
        '                    throw AuthException("CAS 登录页跳转不符合 HAR 流程。")',
        "                }",
        "                responseUri = next",
        "                response.close()",
        "                response = send(",
        "                    Request.Builder()",
        "                        .url(responseUri.toString())",
        "                        .get()",
        "                        .apply { browserHeaders().forEach { (k, v) -> header(k, v) } }",
        "                        .build(),",
        "                    jar,",
        "                )",
        "            }",
        "            if (response.code != 200) {",
        "                val snippet = response.body?.string().orEmpty()",
        r'                    .replace(Regex("\\s+"), " ")',
        "                    .take(180)",
        '                throw AuthException("获取 CAS 登录页失败（${response.code}）：$snippet")',
        "            }",
        "            val page = response.body?.string().orEmpty()",
        "            response.close()",
        "            val form = parseLoginForm(page)",
        '            Log.i(TAG, "CAS form ok switch=${form.captchaSwitch} jar=${jar.keys.joinToString(",")}")',
        "            val captchaRequired = requiresCaptcha(responseUri, account.trim(), jar)",
        "            // HAR 成功样本：captchaSwitch=2 但 checkNeedCaptcha isNeed=false，且 POST captcha 为空。",
        '            if (captchaRequired && form.captchaSwitch == "2" && captcha.trim().isEmpty()) {',
        "                throw AuthException(",
        '                    "本次登录要求学校滑块验证码；当前版本未集成滑块交互，请先用学校官方页面完成验证。",',
        "                )",
        "            }",
        '            if (captchaRequired && form.captchaSwitch != "2" && captcha.trim().isEmpty()) {',
        '                throw AuthException("本次登录要求验证码，请输入学校验证码后重试。")',
        "            }",
        "",
        "",
    ]
)

text = text[:start] + neu + text[end:]

old_post = nl.join(
    [
        "            val encryptedPassword = CasPasswordEncryptor.encrypt(password, form.passwordSalt)",
        "            val postUri = URI(",
        "                responseUri.scheme,",
        "                responseUri.authority,",
        '                "/authserver/login",',
        "                null,",
        "                null,",
        "            )",
        "            val formBodyBuilder = FormBody.Builder()",
        '                .add("_eventId", form.eventId)',
        '                .add("cllt", form.loginType)',
        '                .add("dllt", form.loginMode)',
        '                .add("execution", form.execution)',
        '                .add("lt", form.lt)',
        '                .add("username", account.trim())',
        '                .add("password", encryptedPassword)',
        '            if (captchaRequired) formBodyBuilder.add("captcha", captcha.trim())',
    ]
)

new_post = nl.join(
    [
        "            val encryptedPassword = CasPasswordEncryptor.encrypt(password, form.passwordSalt)",
        "            // HAR POST target keeps nested service query (not bare /authserver/login).",
        "            val postUrl =",
        '                "$LOGIN_URI?service=${java.net.URLEncoder.encode(nestedService, "UTF-8")}"',
        "            val postUri = URI(postUrl)",
        "            val formBodyBuilder = FormBody.Builder()",
        '                .add("_eventId", form.eventId)',
        '                .add("cllt", form.loginType)',
        '                .add("dllt", form.loginMode)',
        '                .add("execution", form.execution)',
        '                .add("lt", form.lt)',
        '                .add("username", account.trim())',
        '                .add("password", encryptedPassword)',
        "                // HAR always sends captcha= even when empty.",
        '                .add("captcha", captcha.trim())',
    ]
)

if old_post not in text:
    raise SystemExit("POST block not found")
text = text.replace(old_post, new_post, 1)

path.write_text(text, encoding="utf-8")
print("patched ok")
print("nestedService", "nestedService" in text)
print("skip=skip", "skip=skip" in text)
print("always captcha", '.add("captcha", captcha.trim())' in text)
