# 贺州学院

校园生活的综合收纳与管理入口。当前交付为 **Android 原生（Kotlin + Jetpack Compose）**。

归档（均不参与构建）：

- `legacy-flutter/`：更早的 Flutter 草稿
- `legacy-flutter-remake/`：曾短暂作为 `v2.0.0` 主线的 Flutter 重制版

## 构建与运行

```powershell
.\gradlew.bat :app:assembleDebug
```

Debug APK：`app\build\outputs\apk\debug\app-debug.apk`

Android Studio 打开本仓库根目录即可同步 Gradle 并运行到真机/模拟器。

包名：`com.hzuu.hzu_timetable`

## 功能

- CAS → 教务 SSO → `JSESSIONID` → 个人课表（对齐既有 HAR 流程）
- 记住账号密码（EncryptedSharedPreferences）
- 会话恢复 / 退出登录

## 技术栈

- Kotlin 2.2 / AGP 8.11 / Compose BOM 2024.10
- OkHttp（手动跟随重定向；`;jsessionid=` hop 走系统 curl）
- AES-CBC 密码加密（与 CAS `encrypt.js` 一致）

接口字段说明见 [`docs/hzu-har-api.md`](docs/hzu-har-api.md)。

## 说明

教务主机 `jwglxt.hzxy.edu.cn` 仍为 HTTP；`network_security_config` 仅对该域名放行明文。学年学期 `xnm=2026`、`xqm=3` 与开学日仍硬编码，后续应从教务初始化数据解析。
