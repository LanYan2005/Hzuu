# 贺州学院 Flutter 回迁交接

更新日期：2026-03-19（UTC+8）  
工程路径：`D:\Agent_develop\HzuFlutter`  
对照原生：`D:\Agent_develop\Hzuu`  
包名：`com.hzuu.hzu_timetable`

## 当前形态

新建 Flutter 工程。行为真源为原生 Kotlin 工程；旧 `legacy-flutter` 仅作参考。

## 进度

| 步骤 | 状态 |
| --- | --- |
| 0 脚手架 + 文档 | 完成 |
| 1 网络层 | 完成 |
| 2 登录与会话 | 完成 |
| 3 课表 | 完成 |
| 4 校园服务 + 首页 | 完成 |
| 5 验收 | 待真机联调 |

详见 `docs/MIGRATION_PLAN.md`、`docs/ACCEPTANCE.md`。

## 关键路径

| 职责 | 路径 |
| --- | --- |
| CAS 登录 | `lib/src/auth/campus_auth_service.dart` |
| 会话 | `lib/src/session/timetable_session.dart` |
| 课表 | `lib/src/api/timetable_api.dart` + `ui/timetable_page.dart` |
| 分页壳 | `lib/src/api/campus_paged_client.dart` |
| 通知 / 成绩 / 考试 / 空教室 | `lib/src/api/*_api.dart` + `ui/*_page.dart` |
| 首页磁贴 | `lib/src/ui/home_placeholder.dart` |
| `;jsessionid=` curl | `semi_path_http.dart` + Android `SemiPathHttp.kt` |

## 构建

```powershell
cd D:\Agent_develop\HzuFlutter
flutter pub get
flutter analyze
flutter run
```

## 下一步

Step 5：真机按 `docs/ACCEPTANCE.md` 验收登录 → 课表 → 各服务页。

## 约定

- 不主动 git commit，除非用户要求。
- 勿在日志/截图/交接中复述真实凭据。
