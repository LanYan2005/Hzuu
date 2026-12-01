# 贺州学院

校园生活的综合收纳与管理入口，让校园日常与各类安排尽在一处。

Android / iOS 原生 Flutter App；Web 只用于 UI 预览。

## 原生平台运行

```powershell
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

Android Debug APK：`flutter build apk --debug`，产物位于 `build/app/outputs/flutter-apk/app-debug.apk`。

iOS 使用 macOS 与 Xcode：连接 iPhone 或启动 iOS 模拟器，再运行 `flutter run -d DEVICE_ID`。本 Windows 环境没有 iOS 构建工具或 iPhone 模拟器，故 iOS 构建须在 macOS 完成。

Web UI 预览：`flutter run -d chrome`；不是交付平台。

## 真实登录 / 课表接口状态

解析器与课表客户端在：

- `lib/src/timetable_api.dart`：按 HAR 里的 `kbList`、`xsxx`、`xqjmcMap` 解析实际字段；课程节次从 `jc` / `jcor` 读取；API 客户端要求 HTTPS，并使用 `gnmkdm`、`xnm`、`xqm`、`kzlx` 这些抓包请求字段。
- `lib/src/timetable_session.dart`：内存会话仓库，只能接收学校确认的原生会话参数，不将浏览器捕获的 CAS ticket / `CASTGC` / `JSESSIONID` 当作移动会话令牌。
- `lib/src/auth_service.dart`：检查 HTTPS CAS 跳转；拒绝把 HTTP 降级跳转作为成功登录。

**所给 HAR 尚不支持实际登录取数上线。** 抓包的 CAS 票据交换跳转至 `http://jwglxt.hzxy.edu.cn`，个人课表端点也为 HTTP；Android 明确禁止明文网络，iOS 使用 ATS。登录表单不提交凭据，默认保持原生界面预览；可明确选择“先看看演示课表”查看样例。演示页面会标出“演示课表”，避免把样例误认为真实个人数据。

需学校提供：正式 HTTPS 教务 API/主机、受支持的原生 SSO 回调与会话交换方案，以及当前学期编码来源。资料齐备后，可将 `HzuTimetableApi.fetchWeek` 接到已认证会话，再由 `TimetableSession` 展示真实课表。接口字段细节见 [`docs/hzu-har-api.md`](docs/hzu-har-api.md)。

## 校验

```powershell
flutter analyze
flutter test
```
