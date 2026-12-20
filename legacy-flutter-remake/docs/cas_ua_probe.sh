UA='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36 NetType/'
UA_MOBILE='Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36'
SKIP='https://authserver.hzxy.edu.cn/authserver/login?skip=skip&service=https%3A%2F%2Fauthserver.hzxy.edu.cn%2Fauthserver%2Flogin%3Fservice%3Dhttp%253A%252F%252Fjwglxt.hzxy.edu.cn%252Fsso%252Fjziotlogin'
check() {
  local name="$1"; local ua="$2"; local cj="/data/local/tmp/cj_$name.txt"
  rm -f "$cj"
  /system/bin/curl -sS -m 20 -c "$cj" -b "org.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE=zh_CN" \
    -H "User-Agent: $ua" -H "Accept-Language: zh-CN,zh;q=0.9" \
    -H "Accept: text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8" \
    "$SKIP" -o /data/local/tmp/b_$name.html
  echo "$name LOGIN cookies:" $(awk '!/^#/ && NF>=7 {printf "%s ", $6}' "$cj")
  TS=$(date +%s%3N)
  echo -n "$name CHECK: "
  /system/bin/curl -sS -m 15 -b "$cj" -c "$cj" \
    -H "User-Agent: $ua" -H "Accept-Language: zh-CN,zh;q=0.9" \
    -H "Accept: application/json, text/javascript, */*; q=0.01" \
    -H "X-Requested-With: XMLHttpRequest" \
    -H "Referer: $SKIP" \
    "https://authserver.hzxy.edu.cn/authserver/checkNeedCaptcha.htl?username=testuser&_=$TS"
  echo
}
check desktop "$UA"
check mobile "$UA_MOBILE"