from pathlib import Path

ROOT = Path(r"D:\Agent_develop\Hzuu\app\src\main\kotlin\com\hzuu\hzu_timetable\ui")

# ExamsScreen ExamCard
p = ROOT / "ExamsScreen.kt"
t = p.read_text(encoding="utf-8")
old = """private fun ExamCard(
    item: ExamItem,
    now: LocalDateTime,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
) {
    val days = ExamApi.daysUntil(item.startAt, now)
    val (chip, chipBg, chipFg) = when {
        days == null -> Triple("待定", Color(0xFFEFEEEA), Color(0xFF2F312E))
        days < 0 -> Triple("已结束", Color(0xFFEFEEEA), Color(0xFF2F312E))
        days == 0L -> Triple("今天", Color(0xFFFFEDE5), Color(0xFF532200))
        days == 1L -> Triple("明天", Color(0xFFFFEDE5), Color(0xFF532200))
        else -> Triple("${days}天后", c.badgeBg, c.badgeFg)
    }"""
new = """private fun ExamCard(
    item: ExamItem,
    now: LocalDateTime,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
) {
    val c = campusPalette()
    val days = ExamApi.daysUntil(item.startAt, now)
    val (chip, chipBg, chipFg) = when {
        days == null -> Triple("待定", c.tileStone, c.onTileStone)
        days < 0 -> Triple("已结束", c.tileStone, c.onTileStone)
        days == 0L -> Triple("今天", c.tileAmber, c.onTileAmber)
        days == 1L -> Triple("明天", c.tileAmber, c.onTileAmber)
        else -> Triple("${days}天后", c.badgeBg, c.badgeFg)
    }"""
if old not in t:
    raise SystemExit("ExamCard block missing")
p.write_text(t.replace(old, new), encoding="utf-8")
print("ExamsScreen OK")

# NoticesScreen NoticeCard
p = ROOT / "NoticesScreen.kt"
t = p.read_text(encoding="utf-8")
old = """    val chipBg = when {
        item.pinned -> Color(0xFFFFEDE5)
        item.unread -> c.badgeBg
        else -> Color(0xFFEFEEEA)
    }
    val chipFg = when {
        item.pinned -> Color(0xFF532200)
        item.unread -> c.badgeFg
        else -> Color(0xFF2F312E)
    }"""
new = """    val c = campusPalette()
    val chipBg = when {
        item.pinned -> c.tileAmber
        item.unread -> c.badgeBg
        else -> c.tileStone
    }
    val chipFg = when {
        item.pinned -> c.onTileAmber
        item.unread -> c.badgeFg
        else -> c.onTileStone
    }"""
if old not in t:
    raise SystemExit("NoticeCard chips missing")
p.write_text(t.replace(old, new), encoding="utf-8")
print("NoticesScreen OK")

# HomeScreen tiles + chips
p = ROOT / "HomeScreen.kt"
t = p.read_text(encoding="utf-8")
old = """            bg = Color(0xFFFFEDEB),
            fg = Color(0xFF591B1D),
            openTimetable = true,
        ),
        ServiceTile(
            id = "exam-time",
            title = "考试时间",
            subtitle = examHint ?: "近期考试安排",
            icon = Icons.Filled.EventNote,
            bg = Color(0xFFFFEDE5),
            fg = Color(0xFF532200),
            openExams = true,
        ),
        ServiceTile(
            id = "exam-grades",
            title = "考试成绩",
            subtitle = gradeHint ?: "已出分课程",
            icon = Icons.Filled.School,
            bg = Color(0xFFFFEDEB),
            fg = Color(0xFF591B1D),
            openGrades = true,
        ),
        ServiceTile(
            id = "empty-rooms",
            title = "空教室",
            subtitle = "第 ${repository.referenceWeek} 周可查",
            icon = Icons.Filled.MeetingRoom,
            bg = Color(0xFFE9F4EA),
            fg = Color(0xFF29332C),
            openEmptyRooms = true,
        ),
        ServiceTile(
            id = "gpa",
            title = "学分绩点",
            subtitle = "GPA 概览",
            icon = Icons.Filled.Analytics,
            bg = Color(0xFFEFEEEA),
            fg = Color(0xFF2F312E),
        ),"""
new = """            bg = c.tileRose,
            fg = c.onTileRose,
            openTimetable = true,
        ),
        ServiceTile(
            id = "exam-time",
            title = "考试时间",
            subtitle = examHint ?: "近期考试安排",
            icon = Icons.Filled.EventNote,
            bg = c.tileAmber,
            fg = c.onTileAmber,
            openExams = true,
        ),
        ServiceTile(
            id = "exam-grades",
            title = "考试成绩",
            subtitle = gradeHint ?: "已出分课程",
            icon = Icons.Filled.School,
            bg = c.tileRose,
            fg = c.onTileRose,
            openGrades = true,
        ),
        ServiceTile(
            id = "empty-rooms",
            title = "空教室",
            subtitle = "第 ${repository.referenceWeek} 周可查",
            icon = Icons.Filled.MeetingRoom,
            bg = c.tileSage,
            fg = c.onTileSage,
            openEmptyRooms = true,
        ),
        ServiceTile(
            id = "gpa",
            title = "学分绩点",
            subtitle = "GPA 概览",
            icon = Icons.Filled.Analytics,
            bg = c.tileStone,
            fg = c.onTileStone,
        ),"""
if old not in t:
    raise SystemExit("Home tiles missing")
t = t.replace(old, new)
t = t.replace(
    "chipBg = if (next != null) Color(0xFFFFEDE5) else c.badgeBg,\n"
    "                    chipFg = if (next != null) Color(0xFF532200) else c.badgeFg,",
    "chipBg = if (next != null) c.tileAmber else c.badgeBg,\n"
    "                    chipFg = if (next != null) c.onTileAmber else c.badgeFg,",
)
t = t.replace(
    "chipBg = Color(0xFFFFEDE5),\n                        chipFg = Color(0xFF532200),",
    "chipBg = c.tileAmber,\n                        chipFg = c.onTileAmber,",
)
p.write_text(t, encoding="utf-8")
print("HomeScreen OK")

# TodayScreen banners
p = ROOT / "TodayScreen.kt"
t = p.read_text(encoding="utf-8")
t2 = (
    t.replace("bannerBg = Color(0xFFE9F4EA)", "bannerBg = c.tileSage")
    .replace("bannerFg = Color(0xFF29332C)", "bannerFg = c.onTileSage")
    .replace("bannerBg = Color(0xFFFFEDE5)", "bannerBg = c.tileAmber")
    .replace("bannerFg = Color(0xFF532200)", "bannerFg = c.onTileAmber")
)
if t2 == t:
    raise SystemExit("Today banners not changed")
p.write_text(t2, encoding="utf-8")
print("TodayScreen OK")
