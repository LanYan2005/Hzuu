# 校园教务服务接口（考试 / 成绩 / 空教室 / 通知）

来源 HAR（仅作结构对照，**不入库 Cookie / 账号 / 票据 / 原文成绩姓名**）：

| HAR 文件 | 对应能力 |
| --- | --- |
| `2026_12_17_12_26_27.har` | 教务通知 |
| `2026_12_17_12_28_44.har` | 考试成绩 |
| `2026_12_17_12_30_22.har` | 空教室 |
| `2026_12_17_12_32_02.har` | 考试时间 |

主机与会话与现有课表一致：

- Origin：`http://jwglxt.hzxy.edu.cn`
- 路径前缀：`/jwglxt/...`
- 鉴权：登录后 Cookie（`JSESSIONID` 等），请求头带 `Cookie`、`X-Requested-With: XMLHttpRequest`、`Referer: http://jwglxt.hzxy.edu.cn/jwglxt/`
- 通用请求体：`application/x-www-form-urlencoded`
- 通用分页响应壳：`items` + `totalResult` + `pageSize` + `currentPage` + `totalPage`

学期码约定（与课表 / HAR 一致）：

- `xnm`：学年起始年，如 `2025`、`2026`
- `xqm`：`3` = 第一学期，`12` = 第二学期（正方惯例；HAR 中 `xqm=3` 对应 `xqmmc=1`）

---

## 1. 教务通知

**URL**

```
POST http://jwglxt.hzxy.edu.cn/jwglxt/xtgl/xwck_cxMoreXwList.html?doType=query
```

页面壳（HTML，可忽略）：`GET .../xtgl/xwck_cxMoreXwList.html`

**表单（HAR）**

| 字段 | 样例 | 说明 |
| --- | --- | --- |
| `_search` | `false` | 固定 |
| `nd` | 时间戳毫秒 | 防缓存 |
| `queryModel.showCount` | `15` | 每页条数 |
| `queryModel.currentPage` | `1` | 页码 |
| `queryModel.sortName` | ` `（空格） | HAR 为 `+` / 空 |
| `queryModel.sortOrder` | `desc` | 时间倒序 |
| `time` | `0` | 计数器 |

**响应 `items[]` 关键字段**

| 字段 | 含义 |
| --- | --- |
| `xwbt` / `xwbtqc` | 标题（短 / 全） |
| `fbsj` | 发布日期 `yyyy-MM-dd` |
| `fbr` / `fbrxm` | 发布人 |
| `ly` | 来源（如 `jw`） |
| `sfyd` | 是否已读（`0`/`1`） |
| `sfzd` | 是否置顶 |
| `xwbh` | 通知 ID |
| `fbnr` | HTML 正文（含图片相对路径，需拼主机） |

**App 映射**：首页「教务通知」磁贴、底栏「消息」。

**接入注意**

- 列表可先展示标题 + 日期；详情再渲染/净化 `fbnr`。
- 图片路径形如 `../ftp/...`，原生端需归一到 `http://jwglxt.hzxy.edu.cn/...`。

---

## 2. 考试成绩

**URL**

```
POST http://jwglxt.hzxy.edu.cn/jwglxt/cjcx/cjcx_cxXsgrcj.html?doType=query&gnmkdm=N305005
```

**表单（HAR）**

| 字段 | 样例 | 说明 |
| --- | --- | --- |
| `xnm` | `2025` | 学年；当前学期可能为空列表 |
| `xqm` | `3` | 学期 |
| `sfzgcj` | 空 | 最高成绩相关过滤 |
| `cxbkjgcj` | 空 | |
| `kcbj` | 空 | |
| `pkey` | 空 | |
| `_search` / `nd` / `queryModel.*` / `time` | 同通知 | 分页 |

HAR 中先查 `2026/3` 得 `items=[]`，再查 `2025/3` 得有数据（`totalResult=18`，需翻页）。

**响应 `items[]` 关键字段**

| 字段 | 含义 |
| --- | --- |
| `kcmc` / `kch` | 课程名 / 课程号 |
| `cj` / `bfzcj` | 成绩 |
| `jd` | 绩点 |
| `xf` | 学分 |
| `xfjd` | 学分×绩点 |
| `ksxz` | 考试性质（正常考试等） |
| `kcxzmc` / `kclbmc` | 课程性质 / 类别 |
| `kkbmmc` | 开课学院 |
| `xnmmc` / `xqmmc` | 学年名 / 学期名 |
| `xnm` / `xqm` | 学年码 / 学期码 |
| `jxbmc` | 教学班 |
| `bj` | 班级 |
| `jsxm` | 教师（PII） |
| `cjsfzf` | 是否作废 |

**App 映射**：首页「考试成绩」；可汇总均分 / 已出分门数。

**接入注意**

- 默认查「当前学期」；若空，回退上一学期（与 HAR 行为一致）。
- 分页：`showCount` 可调大，或循环 `currentPage` 直到收齐。
- 勿把学号姓名写入日志。

---

## 3. 空教室

**URL**

```
POST http://jwglxt.hzxy.edu.cn/jwglxt/cdjy/cdjy_cxKxcdlb.html?doType=query&gnmkdm=N2155
```

页面壳：`GET .../cdjy/cdjy_cxKxcdlb.html?gnmkdm=N2155&layout=default`  
校区下拉：`xqh_id` → `1` 东校区，`2` 西校区（HAR 默认西校区）。

**表单（HAR 一次查询）**

| 字段 | 样例 | 说明 |
| --- | --- | --- |
| `xqh_id` | `2` | 校区 |
| `xnm` / `xqm` | `2026` / `3` | 学年学期 |
| `zcd` | `8192` | **周次 bitmask**：第 N 周 = `1 << (N-1)`；`8192=2^13` → 第 14 周 |
| `xqj` | `3` | 星期几（1–7） |
| `jcd` | `16` | **节次 bitmask**：第 P 节 = `1 << (P-1)`；`16=2^4` → 第 5 节 |
| `jyfs` | `0` | 借用方式相关 |
| `cdlb_id` / `cdmc` / `lh` / `qszws` / `jszws` 等 | 空 | 过滤条件 |
| `queryModel.sortName` | `cdbh ` | 按场地编号 |
| `queryModel.sortOrder` | `asc` | |
| 分页字段 | 同其它 | HAR 中 `totalResult=759`，必须分页或提高 `showCount` |

**响应 `items[]` 关键字段**

| 字段 | 含义 |
| --- | --- |
| `cdmc` / `cdbh` | 教室名 / 编号 |
| `jxlmc` | 教学楼 |
| `lh` | 楼号/房间相关 |
| `zws` | 座位数 |
| `cdlbmc` | 场地类别 |
| `xqmc` / `xqh_id` | 校区 |
| `sfkjy` / `sfkpk` | 可否借用 / 可否排课 |

**App 映射**：首页「空教室」；筛选：校区 + 周次 + 星期 + 节次（可多选节次 OR 成 bitmask）。

**接入注意**

```text
zcd = 1 shl (week - 1)
jcd = OR of (1 shl (period - 1)) for each selected period
```

- 查询条件强依赖「当前教学周」，与课表 `referenceWeek` 对齐。
- 结果量很大，UI 默认只拉第一页（15/30 条）并支持加载更多。

---

## 4. 考试时间

**URL**

```
POST http://jwglxt.hzxy.edu.cn/jwglxt/kwgl/kscx_cxXsksxxIndex.html?doType=query&gnmkdm=N358105
```

**表单（HAR）**

| 字段 | 样例 | 说明 |
| --- | --- | --- |
| `xnm` / `xqm` | `2025` / `3` | 学年学期；当前学期可能暂无安排 |
| `ksmcdmb_id` / `kch` / `kc` / `ksrq` / `kkbm_id` | 空 | 过滤 |
| 分页字段 | 同其它 | |

HAR：`2026/3` 空；`2025/3` 有 9 条。

**响应 `items[]` 关键字段**

| 字段 | 含义 |
| --- | --- |
| `kcmc` / `kch` | 课程 |
| `kssj` | 考试时间，如 `2026-01-17(08:30-10:00)` |
| `cdmc` / `cdxqmc` | 考场 / 校区 |
| `ksmc` | 考试批次名 |
| `ksfs` | 考试方式（机考等） |
| `jsxx` | 教师信息 |
| `sksj` / `jxdd` | 原上课时间 / 地点（参考） |
| `xnmc` / `xqmmc` / `xnm` / `xqm` | 学期信息 |
| `xf` / `jxbmc` | 学分 / 教学班 |

**App 映射**：首页「考试时间」；消息页「近期提醒」可合并即将到来的考试。

**接入注意**

- 解析 `kssj` 成日期+起止，便于倒计时。
- 当前学期为空时提示「暂未发布」，并可选展示上一学期历史安排。

---

## 5. 与现有工程的关系

已有能力：

- CAS 登录 + Cookie → `CampusAuthService` / `TimetableSession`
- 课表：`POST .../kbcx/xskbcx_cxXsgrkb.html`（另见 `docs/hzu-har-api.md`）
- 首页磁贴目前对非课表服务走「即将开放」预览

建议新增（逐步）：

```text
data/api/
  CampusPagedClient.kt     # 共用 POST + Cookie + 分页壳解析
  NoticeApi.kt
  GradeApi.kt
  EmptyRoomApi.kt
  ExamApi.kt
data/model/
  NoticeItem / GradeItem / EmptyRoom / ExamItem
ui/
  HomeScreen 磁贴接入真实数据
  NoticesScreen 列表
  （成绩 / 考试 / 空教室 详情页或 BottomSheet）
```

会话复用：`TimetableSession` 暴露 `sessionCookie`、`yearCode`、`semesterCode`、`referenceWeek`，四接口共用，不另开登录。

---

## 6. 接入顺序（一点一点来）

| 顺序 | 能力 | 原因 | 状态 |
| --- | --- | --- | --- |
| 1 | **教务通知** | 参数最少、与学期无关，最快打通「消息」页 | ✅ 已接入（`NoticeApi` + 消息页 / 首页磁贴） |
| 2 | **考试成绩** | 参数与课表同为 `xnm/xqm`，空学期回退逻辑清晰 | ✅ 已接入（`GradeApi` + `GradesScreen`，当前学期空则回退上年） |
| 3 | **考试时间** | 同成绩学期逻辑；可喂首页提醒 | ✅ 已接入（`ExamApi` + `ExamsScreen`，首页近期提醒） |
| 4 | **空教室** | 依赖周次/节次 bitmask + 校区，交互最多 | ✅ 已接入（`EmptyRoomApi` + 筛选页，默认本周今日近节次） |

每步验收：

1. 用现会话 Cookie 拉到 JSON `items`
2. 解析进 model，UI 展示非演示文案
3. 401/非 JSON → 提示重新登录（与课表一致）
4. 不写 PII 到日志；文档与代码不提交 HAR 原文

---

## 7. 安全与合规

- HAR 含登录态，**不要**提交到 git；本文件只记 URL / 字段名 / 语义。
- 教务主机当前为 **HTTP**；App 已允许该主机明文，后续若学校提供 HTTPS 应优先切换。
- 成绩、学号、姓名仅内存展示，不做明文落盘。

---

## 学生评教（N401605）

来源 HAR：`authserver.hzxy.edu.cn_2026_12_23_21_10_20_评价.har`（仅作结构对照，**不入库 Cookie / 账号**）。

主机与会话同其它教务接口：`http://jwglxt.hzxy.edu.cn`，`Cookie` + `X-Requested-With` + `Referer`。

| 步骤 | 方法 | 路径 |
| --- | --- | --- |
| 列表 | POST | `/jwglxt/xspjgl/xspj_cxXspjIndex.html?doType=query&gnmkdm=N401605` |
| 汇总 | POST | `/jwglxt/xspjgl/xspj_cxXspjqk.html?gnmkdm=N401605` → `wpgs/bcgs/tjgs` |
| 问卷 | POST | `/jwglxt/xspjgl/xspj_cxXspjDisplay.html?gnmkdm=N401605`（HTML） |
| 校验 | POST | `xspj_cxSftf` / `xspj_cxInsjjg` / `xspj_cxInmffz` |
| 保存 | POST | `/jwglxt/xspjgl/xspj_bcXspj.html?gnmkdm=N401605` |
| 提交 | POST | `/jwglxt/xspjgl/xspj_tjXspj.html?gnmkdm=N401605` |

列表分页与通用壳一致；HAR 排序：`queryModel.sortName=kcmc,jzgmc `、`sortOrder=asc`。

列表项关键字段：`kcmc`、`jsxm`/`jzgmc`、`jxb_id`、`kch_id`、`jgh_id`、`xsdm`、`tjzt`（`-1` 未评 / `0` 已保存 / `1` 已提交）、`pjmbmcb_id`、`sfcjlrjs`。

问卷 HTML：父指标为 `table.table-xspj[data-pjzbxm_id]`，题目为 `tr.tr-xspj`，选项 radio 带 `data-dyf` / `data-pfdjdmxmb_id`；保存提交体为 `modelList[0].xspjList[i].childXspjList[j].*`。

App 映射：首页「学生评教」→ `EvalScreen`（列表 + 详情双按钮保存/提交）。
