UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
CJ=/data/local/tmp/cas_new.txt
rm -f $CJ
# seed locale like HAR
echo -e "# Netscape HTTP Cookie File\nauthserver.hzxy.edu.cn\tFALSE\t/\tFALSE\t0\torg.springframework.web.servlet.i18n.CookieLocaleResolver.LOCALE\tzh_CN" > $CJ
URL="https://authserver.hzxy.edu.cn/authserver/login?service=http%3A%2F%2Fjwglxt.hzxy.edu.cn%2Fsso%2Fjziotlogin&sessionid="
# manual hop limited: get headers only
for n in 1 2 3 4 5 6; do
  /system/bin/curl -sS -m 20 -D /data/local/tmp/h.txt -o /data/local/tmp/b.html -c $CJ -b $CJ \
    -H "User-Agent: $UA" -H "Accept: text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8" \
    -H "Accept-Language: zh-CN,zh;q=0.9" \
    "$URL" || true
  CODE=$(awk "NR==1{print \$2}" /data/local/tmp/h.txt)
  LOC=$(grep -i "^Location:" /data/local/tmp/h.txt | head -1 | sed "s/[Ll]ocation: //" | tr -d "\r")
  echo "HOP $n code=$CODE loc=$(echo "$LOC" | cut -c1-120)"
  if [ "$CODE" = "200" ]; then
    echo "GOT_200"
    grep -o "captchaSwitch[^\"]*\"[^\"]*\"" /data/local/tmp/b.html | head -1
    break
  fi
  # stop if leaves authserver (weixin)
  echo "$LOC" | grep -q "authserver.hzxy.edu.cn" || { echo "LEFT_AUTHSERVER"; break; }
  # absolutize
  case "$LOC" in
    http*) URL="$LOC" ;;
    /*) URL="https://authserver.hzxy.edu.cn$LOC" ;;
    *) URL="$LOC" ;;
  esac
done
echo "FINAL_URL_KEYS"; echo "$URL" | sed "s/[?&]/n/g" | head -20
echo COOKIE_NAMES; awk "!/^#/ && NF{print \$6}" $CJ
TS=$(date +%s%3N)
# If we have skip page 200 use it as referer; else use skip nested directly
SKIP="https://authserver.hzxy.edu.cn/authserver/login?skip=skip&service=https%3A%2F%2Fauthserver.hzxy.edu.cn%2Fauthserver%2Flogin%3Fservice%3Dhttp%253A%252F%252Fjwglxt.hzxy.edu.cn%252Fsso%252Fjziotlogin"
if [ "$CODE" != "200" ]; then
  /system/bin/curl -sS -m 20 -c $CJ -b $CJ -H "User-Agent: $UA" -H "Accept-Language: zh-CN,zh;q=0.9" "$SKIP" -o /data/local/tmp/b.html
  echo "FETCH_SKIP code=$?"
fi
echo CHECK:
/system/bin/curl -sS -m 15 -b $CJ -c $CJ \
  -H "User-Agent: $UA" -H "Accept: application/json, text/javascript, */*; q=0.01" \
  -H "X-Requested-With: XMLHttpRequest" -H "Accept-Language: zh-CN,zh;q=0.9" \
  -H "Referer: $SKIP" \
  "https://authserver.hzxy.edu.cn/authserver/checkNeedCaptcha.htl?username=testuser&_=$TS"
echo