# 贺州学院项目交接

更新日期：2026-12-01（UTC+8）  
项目路径：`D:\Agent_develop\Hzuu`  
Android 设备：moto g(100)，Android 12，设备 ID `ZY22C9J842`  
包名：`com.hzuu.hzu_timetable`

## 明天的目标：UI 设计改版

用户下一步计划是调整 UI 设计。开始改版前：

1. 先查看当前登录页、课表页及主题文件，沿用真实登录/课表会话逻辑，不要以 UI 重构覆盖数据链路。
2. 与用户快速确认或根据用户给的新参考图确定风格、信息层级和页面范围；优先改现有 Flutter 页面与组件，避免无关改动。
3. 账号密码已经接入系统安全存储。UI 改版时保留“记住账号密码”开关、状态加载、错误显示、密码显隐和演示模式入口。
4. 用户曾在对话中发送过登录凭据，也曾有一次手机截图把密码明文显示。任何后续日志、截图、测试或交接内容都不得收集、复述或复制凭据；新截图应先确保密码隐藏或只截无敏感区域。
5. 不提交 Git，除非用户明确要求。

## 当前功能与技术状态

- Flutter 应用已接入基于 HAR 的真实 CAS → 教务 SSO → JSESSIONID → 个人课表 HTTP 请求。
- CAS 密码使用 HAR 中 `encrypt.js` 的 AES-CBC + PKCS7 机制。实现依据：盐作为 UTF-8 key，字符集生成随机 16 字符 IV、随机 64 字符前缀；合成密码 AES 测试通过。测试不含真实凭据。
- CAS 的 `cllt` 已指定为 `userNameLogin`，与成功 HAR 的表单值一致。
- HTTP 请求改为由应用逐跳手动跟随重定向，便于吸收中间响应里的 Cookie。CAS Cookie 和教务 Cookie 分开保存，不跨域转发。
- 新增“记住账号密码”开关。账号和密码由 `flutter_secure_storage` 保存在设备安全存储中；取消勾选后清除保存值。应用重启时异步回填。依赖版本：`flutter_secure_storage: ^11.2.0`。
- 登录页文件：`lib/src/login_page.dart`；安全存储封装：`lib/src/credential_store.dart`；认证流程：`lib/src/auth_service.dart`。
- 最新调试 APK 已构建并安装在 Android 真机：`build\app\outputs\flutter-apk\app-debug.apk`，构建时间约 2026-12-01 00:14。
- 最新已验证：`flutter analyze` 无问题；合成 AES 测试通过。

## 最新真机问题及状态

- 登录已越过 CAS 认证和票据跳转，当前失败提示为：`CAS 登录已返回，但教务系统未建立有效 JSESSIONID。`
- HAR 已脱敏确认教务 `/sso/jziotlogin` 返回 302，并在该响应上设置 `JSESSIONID` 和 `route`，随后通过 `;jsessionid=...` 跳转，再到 `/jwglxt/xtgl/login_slogin.html`，再跳到 `/jwglxt/xtgl/index_initMenu.html`。
- 已将 `_send` 设为禁用自动 redirect，并在每一跳前吸收 Cookie；改动后静态分析、合成 AES 测试通过，APK 重建并重新安装。
- **仍需用户在手机上重新手动提交登录后验证这次 Cookie 修复。** 尚未证实真实账号登录及课表返回成功。不要仅凭安装成功宣称端到端通过。
- 遇到“未返回有效 Cookie”时，下一步记录仅脱敏的逐跳信息：请求 URL 的 scheme/host/path/查询键名、HTTP 状态码、响应 Location 同样只保留结构、Set-Cookie 名称列表、jar 里的 Cookie 名称列表、终点 path。绝对不记录 Location 查询值、Cookie 值、账号/密码或票据。

## 测试状态与已知遗留

- `flutter analyze`：通过（No issues found）。
- 新增 AES 合成测试：通过。
- 完整 `flutter test` 最近仍有 5 项旧测试失败，断言仍按早期 HTTPS 限制、旧 UI 文案和旧错误文本编写；需单独更新测试与实际 HAR/真实 HTTP 实现一致。
- 学年学期 `xnm=2026`、`xqm=3` 及开学日期/周数仍是硬编码，后续应从教务初始化数据动态解析。
- iOS ATS/网络行为尚未实机验证。
- 当前登录页验证码 UI 状态仍固定关闭；历史 HAR 的验证码检查接口对当时账号返回 `isNeed=false`，不能只凭 `captchaSwitch` 配置认定每次登录都需要验证码。若学校实际返回要求验证码，应准确呈现对应流程，不要伪造或跳过验证。

## 重要路径

- `lib/main.dart`：应用入口，真实登录绑定 TimetableSession。
- `lib/src/auth_service.dart`：CAS 登录、动态表单、加密、CAS 票据和教务 Cookie 交换、课表首查。
- `lib/src/timetable_session.dart`：登录态、会话 Cookie、课表仓库。
- `lib/src/timetable_api.dart`：教务课表请求与解析。
- `lib/src/login_page.dart`：登录 UI、记住凭据开关、密码显隐、演示入口。
- `lib/src/credential_store.dart`：平台安全存储薄封装。
- `lib/src/campus_theme.dart`：当前主题和颜色。
- `test/widget_test.dart`：现有测试；需要更新旧断言。
- `HANDOFF.md`：本交接文档。

## 工作区提醒

当前有未提交改动：`lib/main.dart`、`lib/src/auth_service.dart`、`lib/src/credential_store.dart`、`lib/src/hzu_service_factory.dart`、`lib/src/login_page.dart`、`lib/src/timetable_api.dart`、`lib/src/timetable_session.dart`、`pubspec.yaml`、`pubspec.lock`、`test/widget_test.dart`。动手前用 `git diff` 看清已有修改，勿重置或覆盖。
