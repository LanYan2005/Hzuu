from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/app/src/main/kotlin/com/hzuu/hzu_timetable/data/auth/CampusAuthService.kt")
t = p.read_text(encoding="utf-8")

# Show snippets for debugging if replace fails
def show(label, needle, n=300):
    i = t.find(needle)
    print(label, i, repr(t[i : i + n]) if i >= 0 else "MISSING")

show("service", "val service")
show("gate", "if (captchaRequired && form.captchaSwitch")
show("captchaAdd", "formBodyBuilder.add(\"captcha\"")

old_service = (
    '            val service = "http://$TEACHING_HOST/sso/jziotlogin"\n'
    '            var responseUri = URI("$LOGIN_URI?service=${java.net.URLEncoder.encode(service, \\"UTF-8\\")}")'
)
# File may use CRLF
old_service_crlf = old_service.replace("\n", "\r\n")

new_service = (
    '            val teachingService = "http://$TEACHING_HOST/sso/jziotlogin"\n'
    "            // HAR: skip=skip + nested service back through authserver login.\n"
    '            val nestedService =\n'
    '                "$LOGIN_URI?service=${java.net.URLEncoder.encode(teachingService, \\"UTF-8\\")}"\n'
    "            var responseUri = URI(\n"
    '                "$LOGIN_URI?skip=skip&service=${java.net.URLEncoder.encode(nestedService, \\"UTF-8\\")}",\n'
    "            )"
)
new_service_crlf = new_service.replace("\n", "\r\n")

if old_service_crlf in t:
    t = t.replace(old_service_crlf, new_service_crlf)
    print("replaced service CRLF")
elif old_service in t:
    t = t.replace(old_service, new_service)
    print("replaced service LF")
else:
    # tolerant match around encode
    import re
    pat = re.compile(
        r'            val service = "http://\$TEACHING_HOST/sso/jziotlogin"\r?\n'
        r'            var responseUri = URI\("\$LOGIN_URI\?service=\$\{java\.net\.URLEncoder\.encode\(service, \\"UTF-8\\"\)\}"\)'
    )
    m = pat.search(t)
    print("regex", bool(m))
    if m:
        t = pat.sub(new_service_crlf if "\r\n" in t[:200] else new_service, t, count=1)
        print("replaced via regex")
    else:
        raise SystemExit("service block not found")

# Soften slider pre-block
import re
gate_pat = re.compile(
    r'            if \(captchaRequired && form\.captchaSwitch == "2"\) \{.*?\n'
    r'            \}\r?\n'
    r'            if \(captchaRequired && captcha\.trim\(\)\.isEmpty\(\)\) \{.*?\n'
    r'            \}',
    re.S,
)
gate_new = (
    "            if (captchaRequired) {\n"
    '                Log.w(\n'
    "                    TAG,\n"
    '                    "checkNeedCaptcha isNeed=true switch=${form.captchaSwitch}; " +\n'
    '                        "HAR success path posted empty captcha and continued",\n'
    "                )\n"
    "            }\n"
    "            // HAR always posts captcha= (empty when no interactive captcha).\n"
    "            // captchaSwitch=2 is site config for slider type, not proof this attempt needs it."
)
gate_new_crlf = gate_new.replace("\n", "\r\n")
m = gate_pat.search(t)
print("gate match", bool(m))
if not m:
    raise SystemExit("gate not found")
t = gate_pat.sub(gate_new_crlf if "\r\n" in t[:400] else gate_new, t, count=1)

# Always include captcha field
old_cap = '            if (captchaRequired) formBodyBuilder.add("captcha", captcha.trim())'
new_cap = '            formBodyBuilder.add("captcha", captcha.trim())'
if old_cap in t:
    t = t.replace(old_cap, new_cap)
    print("captcha always")
elif old_cap.replace("\n", "\r\n") in t.replace("\n", "\r\n"):
    # already maybe changed
    if 'formBodyBuilder.add("captcha", captcha.trim())' in t and "if (captchaRequired) formBodyBuilder.add(\"captcha\"" not in t:
        print("captcha already always")
    else:
        t = t.replace(
            'if (captchaRequired) formBodyBuilder.add("captcha", captcha.trim())',
            'formBodyBuilder.add("captcha", captcha.trim())',
        )
        print("captcha always via short")
else:
    t = t.replace(
        'if (captchaRequired) formBodyBuilder.add("captcha", captcha.trim())',
        'formBodyBuilder.add("captcha", captcha.trim())',
    )
    print("captcha always fallback", 'formBodyBuilder.add("captcha", captcha.trim())' in t)

t = t.replace(
    "CAS 拒绝了登录请求（HTTP ${response.code}）；可能是账号密码不匹配或验证码未通过。",
    "CAS 拒绝了登录请求（HTTP ${response.code}）；可能是账号密码不匹配，或本次登录需要验证码。",
)

p.write_text(t, encoding="utf-8")
print("OK")
