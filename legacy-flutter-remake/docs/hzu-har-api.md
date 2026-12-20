# HAR 接口结构摘录

来源：`authserver.hzxy.edu.cn_2026_11_29_09_09_31.har`。此处只记接口与字段结构，不包含用户账号、Cookie、认证票据或真实课表内容。

> 考试时间 / 成绩 / 空教室 / 教务通知的 HAR 对照与接入顺序，见 [`campus-services-api.md`](./campus-services-api.md)。

## HAR 中观察到的流程

1. CAS 登录入口：`GET https://authserver.hzxy.edu.cn/authserver/login`，页面表单包含 `username`、`password`、`lt`、`execution` 等字段。
2. 密码提交：`POST https://authserver.hzxy.edu.cn/authserver/login`，请求表单有 `_eventId`、`cllt`、`dllt`、`execution`、`password`、`username`；这是历史浏览器样本，不能视为受支持的原生 App SSO 规范。
3. 登录票据重定向：CAS `service` 指向 `http://jwglxt.hzxy.edu.cn/sso/jziotlogin`，随后在 HTTP 教务主机上兑换票据。
4. 个人课表：`POST http://jwglxt.hzxy.edu.cn/jwglxt/kbcx/xskbcx_cxXsgrkb.html?gnmkdm=N2151`，表单键 `xnm`、`xqm`、`kzlx`。
5. 课表 JSON 含 `kbList`、`xsxx`、`xqjmcMap`、`qsxqj`。课程字段包括 `kcmc`（课程名）、`xm`（教师）、`cdmc`（地点）、`xqj`（星期）、`jc` / `jcor`（节次字符串）、`zcd`（周次描述）、`kclbmc`（类别）。实际 HAR 中节次在 `jc/jcor`，不是 `jcs/jce`。

## 项目中已实现的原生接入部件

- `lib/src/timetable_api.dart`：真实返回结构解析器及表单 API 客户端；解析 `jc/jcor` 节次范围和 `xqjmcMap` 星期名。API 构造要求 HTTPS；POST 使用与 HAR 相同的字段名。
- `lib/src/timetable_session.dart`：只在内存保存会话状态，提供真实课表 repository 接口；拒绝把捕获到的 `CASTGC`、`JSESSIONID`、ticket 或 verify 字段误用为移动端会话令牌。
- `lib/src/auth_service.dart`：检查 HTTPS CAS 登录入口且不跟随未验证的重定向，不提交账号密码。
- Android 配置了网络权限、关闭明文 HTTP；iOS 保持 ATS 默认 HTTPS 要求。

## 尚需学校确认的资料

该 HAR 显示登录票据从 HTTPS 降级到 HTTP，个人课表端点也是 HTTP。Android/iOS App 不应将这条明文票据链路作为实际登录/取数接入；当前 UI 登录不提交账号，Web 仅作预览。

完成真实接入需要学校提供：

1. 学校正式支持的 HTTPS 教务 API 主机或原生 HTTPS SSO 入口。
2. App 的会话交换方式、回调 scheme / Universal Link 和会话失效流程。
3. 当前学期 `xnm`、`xqm`、学期起始周和总周数的数据来源。

收到学校提供的 HTTPS 接口和登录契约后，可把返回的原生会话交给 `TimetableSession.installVerifiedSession`，再由 `HzuTimetableApi.fetchWeek` 拉取个人课表。当前不要把 HAR 内的密码、Cookie、票据或真实课程内容复制进代码或报告。
