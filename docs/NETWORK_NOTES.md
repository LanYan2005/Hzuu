# 网络层说明（Flutter 回迁）

## 主机与协议

| 主机 | 协议 | 用途 |
| --- | --- | --- |
| `authserver.hzxy.edu.cn` | HTTPS | CAS 统一认证 |
| `jwglxt.hzxy.edu.cn` | HTTP | 教务 SSO / 课表 / 校园服务 |

Android：`android:usesCleartextTraffic` 或 `networkSecurityConfig` **仅对教务主机放行明文**。  
iOS：ATS 例外仅针对该主机（本阶段以 Android 为主）。

## 必须保留的行为

1. **所有跳转手动跟随**（`followRedirects: false`），检查 `Location` 后再发下一跳。
2. **CAS cookie jar ≠ 教务 cookie jar**。SSO 桥请求只带 `JSESSIONID` + `route`。
3. **`;jsessionid=` 必须留在 path**。不要用会规范化 path 的 API 重建 URL。
4. **含 `;jsessionid=` 的 GET** 优先走系统 curl（`--http1.1 --path-as-is -g`），避免 Dart HttpClient 挂起。
5. **CAS 客户端强制 IPv4**；教务 plain client 可用系统默认栈。
6. 密码提交前按 CAS 页面 salt 做 **AES-CBC**（与页面 `encrypt.js` 一致）。

## 与「HTTPS 有问题」的关系

早期排查容易归咎于「Flutter HTTPS 不行」。实际卡点是：

- HTTPS→HTTP 降级跳转必须放行；
- path 内 `;jsessionid=` 的客户端兼容性；
- Cookie 域混用导致教务会话建不起来。

原生 OkHttp 与 Flutter `http`/`HttpClient` 都需要同一套对策。回迁后若再出现「无 JSESSIONID」，优先查 Cookie 分离与 curl hop，而不是怀疑 TLS。

## 调试建议

- `debugPrint` 只打 host/path/状态码/cookie **名**，不打 cookie 值与密码。
- 对比原生 logcat tag `HzUU` 与 Flutter 同名步骤日志。
- 真机优先；模拟器可能没有 `/system/bin/curl`。
