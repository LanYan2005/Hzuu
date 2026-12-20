# 贺州学院校园 App（Hzuu）

Flutter 重制版校园课表 / 考务 / 成绩客户端。

- **包名**：`com.hzuu.hzu_timetable`
- **当前版本**：`2.0.0`（versionCode `2`）
- **仓库**：此前为 Android 原生 Compose；自 `v2.0.0` 起主工程切换为 Flutter。原生工程归档在 `legacy-native/`，更早的 Flutter 草稿在 `legacy-flutter/`。

## 本地运行

```bash
flutter pub get
flutter run
```

正式包（使用仓库根目录 `keystore.properties` + `hzuu-release.jks`，勿提交密钥）：

```bash
# Windows 建议指定本机 Gradle 缓存
set GRADLE_USER_HOME=%USERPROFILE%\.gradle
flutter build apk --release
```

产物：`build/app/outputs/flutter-apk/app-release.apk`

## 功能概览

- CAS 登录（记住密码默认开启、保持登录状态、主题色）
- 课表周/日/课程、成绩、考试、空教室、教务通知
