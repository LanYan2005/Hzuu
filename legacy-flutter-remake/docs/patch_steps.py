from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

replacements = [
    (
        "final form = _parseLoginForm(page);\n      final captchaRequired = await _requiresCaptcha(",
        "final form = _parseLoginForm(page);\n      debugPrint('CAS form parsed');\n      final captchaRequired = await _requiresCaptcha(",
    ),
    (
        "final encryptedPassword = encryptPasswordForTesting(",
        "debugPrint('CAS captchaRequired=$captchaRequired');\n      final encryptedPassword = encryptPasswordForTesting(",
    ),
    (
        "response = await _send(\n        http.Request('POST', postUri)",
        "debugPrint('CAS POST start');\n      response = await _send(\n        http.Request('POST', postUri)",
    ),
]

for old, new in replacements:
    if old not in t:
        print("MISSING:", old[:60].replace("\n", "\\n"))
    elif new in t or (old.startswith("debugPrint") is False and new.split("\n")[0] in t and "CAS form parsed" in new and "CAS form parsed" in t):
        # idempotent checks below
        pass
    if old in t and new not in t:
        # avoid double-insert
        marker = new.split("\n")[0] if "debugPrint" in new.split("\n")[0] else None
        if marker and marker in t:
            print("SKIP already:", marker)
            continue
        # special for captchaRequired line
        if "CAS captchaRequired=" in new and "CAS captchaRequired=" in t:
            print("SKIP captcha log")
            continue
        if "CAS POST start" in new and "CAS POST start" in t:
            print("SKIP post start")
            continue
        if "CAS form parsed" in new and "CAS form parsed" in t:
            print("SKIP form")
            continue
        t = t.replace(old, new, 1)
        print("OK:", new.split("\n")[0][:70])

# POST result log
old_post = """..bodyFields = body,
        jar,
      );
      if (!_isRedirect(response.statusCode))"""
new_post = """..bodyFields = body,
        jar,
      );
      debugPrint('CAS POST -> ${response.statusCode}');
      if (!_isRedirect(response.statusCode))"""
if "CAS POST ->" not in t and old_post in t:
    t = t.replace(old_post, new_post, 1)
    print("OK: CAS POST status log")
elif "CAS POST ->" in t:
    print("SKIP POST status")
else:
    print("MISSING POST block")

p.write_text(t, encoding="utf-8")
print("done")
