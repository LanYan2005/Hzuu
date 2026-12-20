# 贺州学院项目交接

更新日期：2026-12-20（UTC+8）
项目路径：`D:\Agent_develop\Hzuu`  
包名：`com.hzuu.hzu_timetable`

## 当前形态

主线为 **Android 原生（Kotlin + Jetpack Compose）**（自 GitHub `main` 从 Flutter `v2.0.0` 迁回）。

- 工程根目录即为 Gradle 工程（`settings.gradle.kts` + `app/`）
- `legacy-flutter/`：更早 Flutter 草稿（对照用，不参与构建）
- `legacy-flutter-remake/`：曾短暂作为主线的 Flutter 重制版（对照用，不参与构建）
- 迁移草稿：`.migration-dump/`（可删）

## 核心代码

| 职责 | 路径 |
|------|------|
| 入口 / 导航 | `app/src/main/kotlin/.../MainActivity.kt` |
| 状态 | `ui/AppViewModel.kt` |
| 登录 UI | `ui/LoginScreen.kt` |
| 首页 | `ui/HomeScreen.kt` |
| 课表 | `ui/TimetableScreen.kt` |
| CAS 登录 | `data/auth/CampusAuthService.kt` |
| 课表 API | `data/api/HzuTimetableApi.kt` |
| 会话 | `data/session/TimetableSession.kt` |
| 凭据存储 | `data/store/CredentialStore.kt` |
| `;jsessionid=` curl | `data/net/SemiPathHttp.kt` |

## 构建状态

- `assembleDebug` 已通过，产物：`app/build/outputs/apk/debug/app-debug.apk`

## 构建

```powershell
.\gradlew.bat :app:assembleDebug
```

## 未解决 / 已知

- 真实账号登录在 Flutter 末期仍偶发「教务未建立有效 JSESSIONID」；原生侧保留了 CAS/教务 Cookie 分离与 `;jsessionid=` curl 回退，需真机再验。
- `xnm` / `xqm` / 开学日硬编码：`2026` / `3` / `2026-09-07`。
- 不提交 Git，除非用户明确要求。
- 勿在日志/截图/交接中复述真实凭据。
