from pathlib import Path

p = Path(r"D:/Agent_develop/Hzuu/lib/src/auth_service.dart")
t = p.read_text(encoding="utf-8")

replacements = [
    (
        "final form = _parseLoginForm(page);",
        "final form = _parseLoginForm(page);\n      debugPrint('CAS form parsed');",
    ),
    (
        """final captchaRequired = await _requiresCaptcha(
        responseUri,
        account.trim(),
        jar,
      );""",
        """debugPrint('CAS checking captcha…');
      final captchaRequired = await _requiresCaptcha(
        responseUri,
        account.trim(),
        jar,
      );
      debugPrint('CAS captcha done: $captchaRequired');""",
    ),
    (
        "response = await _send(\n        http.Request('POST', postUri)",
        "debugPrint('CAS posting login…');\n      response = await _send(\n        http.Request('POST', postUri)",
    ),
    (
        "request.followRedirects = false;",
        "request.followRedirects = false;\n    request.headers.putIfAbsent('Connection', () => 'close');",
    ),
]

for old, new in replacements:
    if old not in t:
        print("MISSING:", repr(old[:60]))
    elif new.strip() in t and old != new:
        # avoid double-apply for some
        if new in t:
            print("SKIP already:", repr(old[:40]))
        else:
            t = t.replace(old, new, 1)
            print("OK:", repr(old[:40]))
    else:
        t = t.replace(old, new, 1)
        print("OK:", repr(old[:40]))

p.write_text(t, encoding="utf-8")
print("written")
