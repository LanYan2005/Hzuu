set -e
CJ=/data/local/tmp/cas2.txt
rm -f $CJ
UA='Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36'
INNER='http://jwglxt.hzxy.edu.cn/sso/jziotlogin'
# nested encode roughly like app
NESTED=$(printf '%s' "https://authserver.hzxy.edu.cn/authserver/login?service=$(printf '%s' "$INNER" | sed 's/:/%3A/g;s/\//%2F/g')")
# use python-less encoding via busybox if needed - try curl --get
LOGIN="https://authserver.hzxy.edu.cn/authserver/login?skip=skip&service=https%3A%2F%2Fauthserver.hzxy.edu.cn%2Fauthserver%2Flogin%3Fservice%3Dhttp%253A%252F%252Fjwglxt.hzxy.edu.cn%252Fsso%252Fjziotlogin"
/system/bin/curl -sS -m 20 -c $CJ -b $CJ -c $CJ \
  -H "User-Agent: $UA" -H "Accept: text/html" \
  -H "Cookie: org.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE=zh_CN" \
  "$LOGIN" -o /data/local/tmp/cas_login2.html
echo LOGIN_OK
grep -o 'captchaSwitch[^;]*' /data/local/tmp/cas_login2.html | head -1
grep -o 'name="execution"[^>]*' /data/local/tmp/cas_login2.html | head -1
grep -o 'pwdEncryptSalt[^>]*' /data/local/tmp/cas_login2.html | head -1
echo COOKIES:
cat $CJ | awk '{print $6}'
TS=$(date +%s%3N)
echo CHECK_TESTUSER:
/system/bin/curl -sS -m 15 -b $CJ -c $CJ \
  -H "User-Agent: $UA" -H "Accept: application/json" -H "X-Requested-With: XMLHttpRequest" \
  -H "Referer: $LOGIN" \
  "https://authserver.hzxy.edu.cn/authserver/checkNeedCaptcha.htl?username=testuser&_=$TS"
echo