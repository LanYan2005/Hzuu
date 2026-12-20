from pathlib import Path
import re

p = Path(r"D:/Agent_develop/Hzuu/app/src/main/kotlin/com/hzuu/hzu_timetable/data/auth/CampusAuthService.kt")
t = p.read_text(encoding="utf-8")

old = '''            val captchaRequired = requiresCaptcha(responseUri, account.trim(), jar)
            // HAR 成功样本：captchaSwitch=2 但 checkNeedCaptcha isNeed=false，且 POST captcha 为空。
            if (captchaRequired && form.captchaSwitch == "2" && captcha.trim().isEmpty()) {
                throw AuthException(
                    "本次登录要求学校滑块验证码；当前版本未集成滑块交互，请先用学校官方页面完成验证。",
                )
            }
            if (captchaRequired && form.captchaSwitch != "2" && captcha.trim().isEmpty()) {
                throw AuthException("本次登录要求验证码，请输入学校验证码后重试。")
            }
'''

new = '''            val captchaRequired = requiresCaptcha(responseUri, account.trim(), jar)
            // HAR 成功样本：captchaSwitch=2 仅表示验证码类型是滑块；真正是否需要看 isNeed。
            // 成功登录的 POST 仍带 captcha=（空字符串），不在客户端预拦截滑块。
            // 若学校确实要求验证码，CAS POST 会非 302，再给出明确错误。
            if (captchaRequired) {
                Log.w(
                    TAG,
                    "checkNeedCaptcha isNeed=true switch=${form.captchaSwitch}; continue with empty captcha per HAR",
                )
            }
'''

# normalize newlines for match
def norm(s: str) -> str:
    return s.replace("\r\n", "\n")

tn = norm(t)
if old not in tn:
    # try flexible regex
    pat = re.compile(
        r'            val captchaRequired = requiresCaptcha\(responseUri, account\.trim\(\), jar\)\n'
        r'            // HAR 成功样本：.*?\n'
        r'            if \(captchaRequired && form\.captchaSwitch == "2".*?\n'
        r'            \}\n'
        r'            if \(captchaRequired && form\.captchaSwitch != "2".*?\n'
        r'            \}\n',
        re.S,
    )
    m = pat.search(tn)
    print("regex", bool(m))
    if not m:
        i = tn.find("val captchaRequired")
        print(repr(tn[i:i+550]))
        raise SystemExit("block not found")
    tn = pat.sub(new, tn, count=1)
else:
    tn = tn.replace(old, new)
    print("exact replaced")

# Prefer CRLF if original had it
if "\r\n" in t[:500]:
    out = tn.replace("\n", "\r\n")
else:
    out = tn

# Also improve non-redirect error text
out = out.replace(
    "CAS 拒绝了登录请求（HTTP ${response.code}）；可能是账号密码不匹配或验证码未通过。",
    "CAS 拒绝了登录请求（HTTP ${response.code}）；可能是账号密码不匹配，或本次登录需要验证码。",
)

p.write_text(out, encoding="utf-8")
print("OK", "continue with empty captcha per HAR" in out)
