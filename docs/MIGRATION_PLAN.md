# 贺州学院 App：Android 原生 → Flutter 回迁计划

更新日期：2026-03-19（UTC+8）

| 项 | 路径 / 说明 |
| --- | --- |
| 原生对照工程（保留不动） | `D:\Agent_develop\Hzuu` |
| 本 Flutter 工程 | `D:\Agent_develop\HzuFlutter` |
| 旧 Flutter 归档（对照） | `D:\Agent_develop\Hzuu\legacy-flutter\` |
| 包名 | `com.hzuu.hzu_timetable` |
| Flutter / Dart | 3.38.x / 3.10.x（本机已验证） |

---

## 1. 可行性结论：**可以切回 Flutter**

先前切到 Android 原生，并不是「Flutter 不能发 HTTPS」，而是登录链路里几处**边缘行为**叠加：

1. **CAS 为 HTTPS，教务为 HTTP**  
   `authserver.hzxy.edu.cn` → 302 到 `http://jwglxt.hzxy.edu.cn/sso/...`，必须允许明文教务主机，并**手动跟随重定向**（不可全局 auto-follow）。
2. **`;jsessionid=` 写在 path 上**  
   Dart `HttpClient` / 部分 OkHttp 机型会在该 hop **挂起**。Flutter 侧与原生侧同一对策：该 hop 走 **系统 `/system/bin/curl`**（`--path-as-is`）。
3. **IPv4 偏好**  
   部分网络环境下 IPv6/双栈异常；CAS 客户端强制查 A 记录。
4. **Cookie 域分离**  
   CAS jar 与教务 jar 分开；SSO 桥只带 `JSESSIONID` + `route`。

原生工程已经把上述对策跑通（登录、课表、成绩/考试/空教室/通知）。这些对策在 Flutter 里同样可实现——旧 `legacy-flutter` 里其实已有 curl / IPv4 雏形；回迁目标是：**以原生为行为真源，在 Flutter 重建同等能力**，而不是原样复活未完成的旧工程。

> 学校侧仍无正式 HTTPS 教务 API；App 继续对 `jwglxt.hzxy.edu.cn` 放行 cleartext，与原生 `network_security_config` 一致。

---

## 2. 产品范围（与原生对齐的 MVP）

| 模块 | 状态目标 | 对照 |
| --- | --- | --- |
| CAS 登录 + 记住密码 | 必达 | `CampusAuthService` / `CredentialStore` |
| 会话恢复 / 退出 | 必达 | `TimetableSession` |
| 个人课表（周视图） | 必达 | `HzuTimetableApi` + `TimetableScreen` |
| 首页磁贴壳 | 必达 | `HomeScreen` + overlay |
| 教务通知 | 必达 | `NoticeApi` |
| 考试成绩 | 必达 | `GradeApi` |
| 考试时间 | 必达 | `ExamApi` |
| 空教室 | 必达 | `EmptyRoomApi` |
| 今日课表 | 随课表附带 | `TodayScreen` 逻辑并入首页或课表 |

非目标（本阶段不做）：iOS 真机联调优先度低于 Android；推送；正式商店上架；验证码交互（仅提示「可能需要验证码」）。

---

## 3. 技术选型

| 层 | 选择 | 理由 |
| --- | --- | --- |
| UI | Flutter Material 3 + 既有校园色板 | 对齐 `CampusTheme` / 旧 `campus_theme.dart` |
| HTTP | `package:http` + `IOClient` | 与 legacy 一致；手动 `followRedirects: false` |
| 加密 | `pointycastle` AES-CBC | 对齐 CAS `encrypt.js` / 原生 `CasPasswordEncryptor` |
| 凭据 | `flutter_secure_storage` | 对齐 EncryptedSharedPreferences 意图 |
| 状态 | 轻量 `ChangeNotifier` / 单例 Session | 先对齐原生 `AppViewModel`，不做过度架构 |
| `;jsessionid=` | `Process` 调系统 curl | 与原生 `SemiPathHttp` 同策略 |
| 明文 HTTP | Android cleartext / NSException（仅教务主机） | 与原生一致 |

---

## 4. 分步实施（严格顺序）

### Step 0 — 工程脚手架（本步）

- [x] `flutter create` → `D:\Agent_develop\HzuFlutter`
- [x] `pubspec` 依赖、包结构、`AndroidManifest` / ATS cleartext
- [x] 复制接口文档（不含 Cookie/账号）

### Step 1 — 网络基础设施

- [x] `Ipv4HttpClient` / `PlainHttpClient`
- [x] `CookieJar`（Set-Cookie 吸收、header 拼装）
- [x] `SemiPathHttp`（curl 回退 + MethodChannel）
- [x] 浏览器 UA / 超时与原生对齐

### Step 2 — 认证与会话

- [x] `CasPasswordEncryptor`
- [x] `CampusAuthService`（对照原生逐步移植，禁止「猜流程」）
- [x] `CredentialStore` + 记住密码
- [x] `TimetableSession`

### Step 3 — 课表

- [x] `HzuTimetableApi` + `TimetableParser`（`jc/jcor`、`xqj`、`zcd`）
- [x] 登录页 / 课表页最小可跑通闭环

### Step 4 — 校园服务 + 首页壳

- [x] 通知 / 成绩 / 考试 / 空教室 API
- [x] `Home` + overlay 导航（对齐原生，不做底部 Tab）

### Step 5 — 验收

- [ ] Debug APK 真机：登录 → 课表 → 各服务页
- [ ] 对照清单 `docs/ACCEPTANCE.md`
- [ ] 更新 `README.md` / `HANDOFF.md`

每完成一步再开下一步；不跨步堆功能。

---

## 5. 代码映射表

| 原生 (Kotlin) | Flutter 目标 |
| --- | --- |
| `data/net/HttpClients.kt` | `lib/src/net/http_clients.dart` |
| `data/net/SemiPathHttp.kt` | `lib/src/net/semi_path_http.dart` |
| `data/net/CookieSupport.kt` | `lib/src/net/cookie_jar.dart` |
| `data/crypto/CasPasswordEncryptor.kt` | `lib/src/crypto/cas_password_encryptor.dart` |
| `data/auth/CampusAuthService.kt` | `lib/src/auth/campus_auth_service.dart` |
| `data/store/CredentialStore.kt` | `lib/src/store/credential_store.dart` |
| `data/session/TimetableSession.kt` | `lib/src/session/timetable_session.dart` |
| `data/api/*` | `lib/src/api/*` |
| `ui/*` | `lib/src/ui/*` |
| `ui/theme/CampusTheme.kt` | `lib/src/ui/theme/campus_theme.dart` |

参考只读：`Hzuu/legacy-flutter/lib/src/*`（旧实现）、`Hzuu/app/src/main/kotlin/...`（行为真源）。

---

## 6. 风险与对策

| 风险 | 对策 |
| --- | --- |
| curl 在部分模拟器缺失 | 真机优先；模拟器失败时明确报错 |
| URI 解析吃掉 `;jsessionid=` | 请求 URL 保持原始字符串；禁止 `Uri` 重建 path |
| 学年学期硬编码 | 暂沿用 `xnm=2026` `xqm=3` 开学日 `2026-09-07`，文档标明待解析 |
| 验证码 | 检测 `captchaSwitch`，失败时给出可读错误，本阶段不做 OCR |
| 误提交密钥 | 不复制 `keystore.properties` / `.jks`；凭据只进 secure storage |

---

## 7. 工作约定

- **原生工程 `Hzuu` 保持可构建**，作为对照与回退。
- 不主动 `git commit` / `push`，除非用户要求。
- 日志、截图、文档中**不写真实账号 / Cookie / ticket**。
- 接口字段说明复用：`docs/hzu-har-api.md`、`docs/campus-services-api.md`。
