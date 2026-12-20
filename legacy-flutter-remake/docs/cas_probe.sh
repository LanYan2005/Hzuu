COOKIEJAR=/data/local/tmp/cas_cj.txt
rm -f $COOKIEJAR
# seed login page
/system/bin/curl -sS -m 20 -c $COOKIEJAR -b $COOKIEJAR -L --max-redirs 3 \
  -H "User-Agent: Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36" \
  -H "Accept: text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8" \
  "https://authserver.hzxy.edu.cn/authserver/login?service=http%3A%2F%2Fjwglxt.hzxy.edu.cn%2Fsso%2Fjziotlogin" -o /data/local/tmp/cas_login.html
echo "LOGIN_CODE=$?"
# extract captchaSwitch
grep -o "captchaSwitch[^\n]*" /data/local/tmp/cas_login.html | head -3
echo "---cookies---"
cat $COOKIEJAR
echo "---check without user---"
TS=$(date +%s%3N)
/system/bin/curl -sS -m 15 -b $COOKIEJAR -c $COOKIEJAR \
  -H "User-Agent: Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36" \
  -H "Accept: application/json, text/javascript, */*; q=0.01" \
  -H "X-Requested-With: XMLHttpRequest" \
  -H "Referer: https://authserver.hzxy.edu.cn/authserver/login" \
  "https://authserver.hzxy.edu.cn/authserver/checkNeedCaptcha.htl?username=testuser&_=$TS"
echo
echo "---check empty user---"
/system/bin/curl -sS -m 15 -b $COOKIEJAR \
  -H "Accept: application/json" -H "X-Requested-With: XMLHttpRequest" \
  "https://authserver.hzxy.edu.cn/authserver/checkNeedCaptcha.htl?username=&_=$TS"
echo