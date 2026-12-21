package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material.icons.filled.Analytics
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.EventNote
import androidx.compose.material.icons.filled.MeetingRoom
import androidx.compose.material.icons.filled.Palette
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.School
import androidx.compose.material.icons.filled.CalendarViewWeek
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import com.hzuu.hzu_timetable.ui.theme.campusPalette

private data class ServiceTile(
    val id: String,
    val title: String,
    val subtitle: String,
    val icon: ImageVector,
    val bg: Color,
    val fg: Color,
    val openTimetable: Boolean = false,
    val openNotices: Boolean = false,
    val openGrades: Boolean = false,
    val openExams: Boolean = false,
    val openEmptyRooms: Boolean = false,
)

private data class ServicePreview(
    val title: String,
    val subtitle: String,
    val lines: List<String>,
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(
    repository: TimetableRepository,
    onOpenTimetable: () -> Unit,
    onOpenNotices: () -> Unit,
    onOpenGrades: () -> Unit,
    onOpenExams: () -> Unit,
    onOpenEmptyRooms: () -> Unit,
    onOpenThemePicker: () -> Unit,
    onSignOut: () -> Unit,
) {
    var week by remember { mutableStateOf<TimetableWeek?>(null) }
    var noticeTotal by remember { mutableStateOf<Int?>(null) }
    var gradeHint by remember { mutableStateOf<String?>(null) }
    var examHint by remember { mutableStateOf<String?>(null) }
    var nextExamTitle by remember { mutableStateOf<String?>(null) }
    var nextExamBody by remember { mutableStateOf<String?>(null) }
    var loading by remember { mutableStateOf(true) }
    var preview by remember { mutableStateOf<ServicePreview?>(null) }
    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant

    LaunchedEffect(repository) {
        loading = true
        runCatching { repository.fetchWeek(repository.referenceWeek) }
            .onSuccess { week = it }
        runCatching { repository.fetchNotices(page = 1, pageSize = 1) }
            .onSuccess { noticeTotal = it.total }
        runCatching { repository.fetchGrades(previousYear = false) }
            .onSuccess { grades ->
                gradeHint = when {
                    grades.items.isEmpty() -> "本学期暂未出分"
                    grades.averageScore != null ->
                        "已出 ${grades.scored.size} 门 · 均分 ${String.format("%.0f", grades.averageScore)}"
                    else -> "已出 ${grades.items.size} 门"
                }
            }
        runCatching { repository.fetchExams(previousYear = false) }
            .onSuccess { exams ->
                val upcoming = exams.upcoming()
                examHint = when {
                    exams.items.isEmpty() -> "本学期暂未发布"
                    upcoming.isNotEmpty() -> "近期 ${upcoming.size} 场"
                    else -> "共 ${exams.items.size} 场"
                }
                val next = upcoming.firstOrNull()
                if (next != null) {
                    nextExamTitle = "${next.courseName} · 考试"
                    nextExamBody = listOf(next.rawTime, next.place)
                        .filter { it.isNotBlank() }
                        .joinToString(" · ")
                } else {
                    nextExamTitle = null
                    nextExamBody = null
                }
            }
        loading = false
    }

    val nowMin = rememberNowMinutes()
    val todayLessons = remember(week) { todayLessonsOf(week) }
    val ongoing = remember(todayLessons, nowMin) { currentLesson(todayLessons, nowMin) }
    val next = remember(todayLessons, nowMin) { nextUpcomingLesson(todayLessons, nowMin) }
    val focus = ongoing ?: next
    val weekLessonCount = remember(week) {
        if (week == null) 0 else (0 until 7).sumOf { week!!.lessonsAt(it).size }
    }
    val badge = week?.className?.takeIf { it.isNotBlank() }
        ?: week?.studentName?.takeIf { it.isNotBlank() }
        ?: "已登录"

    val tiles = listOf(
        ServiceTile(
            id = "timetable",
            title = "课表",
            subtitle = if (weekLessonCount > 0) "本周 $weekLessonCount 节课" else "查看本周安排",
            icon = Icons.Filled.CalendarViewWeek,
            bg = c.tileRose,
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
        ),
        ServiceTile(
            id = "notices",
            title = "教务通知",
            subtitle = noticeTotal?.let { if (it > 0) "$it 条最新公告" else "暂无公告" }
                ?: "最新校园公告",
            icon = Icons.Filled.Campaign,
            bg = surfaceLowest,
            fg = ink,
            openNotices = true,
        ),
    )

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(paper),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .background(surfaceLowest)
                .border(1.dp, outline.copy(alpha = 0.55f))
                .padding(horizontal = 16.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    "${repository.termLabel} · 第 ${repository.referenceWeek} 周",
                    color = muted,
                    fontSize = 11.sp,
                    maxLines = 1,
                )
                Text(
                    "贺州学院",
                    fontSize = 20.sp,
                    fontWeight = FontWeight.Bold,
                    color = ink,
                    letterSpacing = (-0.25).sp,
                )
            }
            Text(
                badge,
                color = ink,
                fontSize = 12.sp,
                maxLines = 1,
                modifier = Modifier.padding(end = 4.dp),
            )
            IconButton(
                onClick = onOpenThemePicker,
                modifier = Modifier.size(36.dp),
            ) {
                Icon(
                    Icons.Filled.Palette,
                    contentDescription = "主题色",
                    tint = muted,
                    modifier = Modifier.size(20.dp),
                )
            }
            Text(
                "退出",
                color = c.danger,
                fontSize = 13.sp,
                fontWeight = FontWeight.Medium,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .clickable(onClick = onSignOut)
                    .padding(horizontal = 10.dp, vertical = 6.dp),
            )
        }

        if (loading && week == null) {
            Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) {
                CircularProgressIndicator(color = c.primary)
            }
        } else {
        Column(
            modifier = Modifier
                .weight(1f)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 14.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            // 焦点课卡片：上课中优先，否则下一节
            val cardTitle: String
            val cardBody: String
            val cardMeta: String
            when {
                ongoing != null -> {
                    cardMeta = "正在上课 · ${ongoing.startsAt}–${ongoing.endsAt}"
                    cardTitle = ongoing.name
                    cardBody = "${ongoing.place} · ${ongoing.teacher}"
                }
                next != null -> {
                    cardMeta = "下一节 · ${next.startsAt}–${next.endsAt}"
                    cardTitle = next.name
                    cardBody = "${next.place} · ${next.teacher}"
                }
                todayLessons.isNotEmpty() -> {
                    cardMeta = "今日课已上完"
                    cardTitle = "今天的课都结束了"
                    cardBody = "共 ${todayLessons.size} 节 · 去课表看看本周安排"
                }
                else -> {
                    cardMeta = "今日无课"
                    cardTitle = "今天没有课程安排"
                    cardBody = "休息一下也好 · 点此进入课表"
                }
            }
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(c.primaryFill)
                    .clickable(onClick = onOpenTimetable)
                    .padding(16.dp),
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        Icons.Filled.Schedule,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(18.dp),
                    )
                    Spacer(Modifier.width(6.dp))
                    Text(
                        cardMeta,
                        color = Color.White,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.weight(1f),
                    )
                    Text("进入课表", color = Color.White.copy(alpha = 0.95f), fontSize = 11.sp)
                    Spacer(Modifier.width(2.dp))
                    Icon(
                        Icons.AutoMirrored.Filled.ArrowForward,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(14.dp),
                    )
                }
                Spacer(Modifier.height(10.dp))
                Text(
                    cardTitle,
                    color = Color.White,
                    fontSize = 18.sp,
                    fontWeight = FontWeight.Bold,
                )
                Spacer(Modifier.height(4.dp))
                Text(cardBody, color = Color.White.copy(alpha = 0.9f), fontSize = 13.sp)
            }

            Column {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        "教务与校园服务",
                        color = ink,
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 15.sp,
                        modifier = Modifier.weight(1f),
                    )
                    Text("点击进入对应功能", color = muted, fontSize = 11.sp)
                }
                Spacer(Modifier.height(10.dp))
                tiles.chunked(2).forEach { row ->
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        row.forEach { tile ->
                            ServiceTileCard(
                                tile = tile,
                                outline = outline,
                                modifier = Modifier.weight(1f),
                                onClick = {
                                    when {
                                        tile.openTimetable -> onOpenTimetable()
                                        tile.openNotices -> onOpenNotices()
                                        tile.openGrades -> onOpenGrades()
                                        tile.openExams -> onOpenExams()
                                        tile.openEmptyRooms -> onOpenEmptyRooms()
                                        else -> preview = previewOf(tile.id)
                                    }
                                },
                            )
                        }
                        if (row.size == 1) Spacer(Modifier.weight(1f))
                    }
                    Spacer(Modifier.height(10.dp))
                }
            }

            Column {
                Text(
                    "近期提醒",
                    color = ink,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 15.sp,
                )
                Spacer(Modifier.height(10.dp))
                ReminderRow(
                    title = todayStatusTitle(todayLessons, nowMin),
                    body = todaySummaryLine(todayLessons, nowMin),
                    chip = todayStatusChip(todayLessons, nowMin),
                    chipBg = if (focus != null) c.tileAmber else c.badgeBg,
                    chipFg = if (focus != null) c.onTileAmber else c.badgeFg,
                    surface = surfaceLowest,
                    outline = outline,
                    ink = ink,
                    muted = muted,
                    onClick = onOpenTimetable,
                )
                Spacer(Modifier.height(8.dp))
                if (nextExamTitle != null) {
                    ReminderRow(
                        title = nextExamTitle!!,
                        body = nextExamBody ?: "查看考试安排",
                        chip = "考试",
                        chipBg = c.tileAmber,
                        chipFg = c.onTileAmber,
                        surface = surfaceLowest,
                        outline = outline,
                        ink = ink,
                        muted = muted,
                        onClick = onOpenExams,
                    )
                    Spacer(Modifier.height(8.dp))
                }
                ReminderRow(
                    title = noticeTotal?.let { "教务通知 · $it 条" } ?: "教务通知",
                    body = "通知 / 成绩 / 考试 / 空教室已可查看",
                    chip = if (noticeTotal != null) "已接入" else "通知",
                    chipBg = c.badgeBg,
                    chipFg = c.badgeFg,
                    surface = surfaceLowest,
                    outline = outline,
                    ink = ink,
                    muted = muted,
                    onClick = onOpenNotices,
                )
            }
            Spacer(Modifier.height(12.dp))
        }
        }
    }

    preview?.let { data ->
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { preview = null },
            sheetState = sheetState,
            containerColor = surfaceLowest,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        ) {
            Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 8.dp)) {
                Text(data.title, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = ink)
                Spacer(Modifier.height(4.dp))
                Text(data.subtitle, color = muted, fontSize = 13.sp)
                Spacer(Modifier.height(14.dp))
                data.lines.forEach { line ->
                    Text(
                        line,
                        color = ink,
                        fontSize = 14.sp,
                        modifier = Modifier.padding(bottom = 8.dp),
                    )
                }
                TextButton(onClick = { preview = null }, modifier = Modifier.align(Alignment.End)) {
                    Text("知道了", color = c.primary, fontWeight = FontWeight.SemiBold)
                }
                Spacer(Modifier.height(12.dp))
            }
        }
    }
}

@Composable
private fun ServiceTileCard(
    tile: ServiceTile,
    outline: Color,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val palette = campusPalette()
    val dark = palette.isDark
    // Dark: opaque well so pastel on-tile glyphs stay readable; light: soft white disc.
    val iconWell = if (dark) palette.surfaceHigh else Color.White.copy(alpha = 0.85f)
    val iconTint = tile.fg
    Column(
        modifier = modifier
            .height(112.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(tile.bg)
            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .padding(14.dp),
        verticalArrangement = Arrangement.SpaceBetween,
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(
                modifier = Modifier
                    .size(36.dp)
                    .clip(CircleShape)
                    .background(iconWell),
                contentAlignment = Alignment.Center,
            ) {
                Icon(tile.icon, null, tint = iconTint, modifier = Modifier.size(20.dp))
            }
            Spacer(Modifier.weight(1f))
            Icon(
                if (
                    tile.openTimetable || tile.openNotices || tile.openGrades ||
                    tile.openExams || tile.openEmptyRooms
                ) {
                    Icons.AutoMirrored.Filled.OpenInNew
                } else {
                    Icons.Filled.ChevronRight
                },
                contentDescription = null,
                tint = tile.fg.copy(alpha = 0.7f),
                modifier = Modifier.size(18.dp),
            )
        }
        Column {
            Text(tile.title, color = tile.fg, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
            Spacer(Modifier.height(2.dp))
            Text(tile.subtitle, color = tile.fg.copy(alpha = 0.8f), fontSize = 12.sp)
        }
    }
}

@Composable
private fun ReminderRow(
    title: String,
    body: String,
    chip: String,
    chipBg: Color,
    chipFg: Color,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
    onClick: () -> Unit,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(surface)
            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .padding(14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(title, color = ink, fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
            Spacer(Modifier.height(4.dp))
            Text(body, color = muted, fontSize = 12.sp)
        }
        Text(
            chip,
            modifier = Modifier
                .clip(RoundedCornerShape(999.dp))
                .background(chipBg)
                .padding(horizontal = 8.dp, vertical = 4.dp),
            color = chipFg,
            fontSize = 11.sp,
        )
    }
}

private fun previewOf(id: String): ServicePreview = when (id) {
    "exam-time" -> ServicePreview(
        title = "考试时间",
        subtitle = "已接入",
        lines = listOf("请从首页「考试时间」进入查看。"),
    )
    "exam-grades" -> ServicePreview(
        title = "考试成绩",
        subtitle = "已接入",
        lines = listOf("请从首页「考试成绩」进入查看。"),
    )
    "empty-rooms" -> ServicePreview(
        title = "空教室查询",
        subtitle = "已接入",
        lines = listOf("请从首页「空教室」进入查询。"),
    )
    "gpa" -> ServicePreview(
        title = "学分绩点",
        subtitle = "统一教务服务 · 即将开放",
        lines = listOf("学分与 GPA 概览即将开放。", "接入后可查看累计学分与平均绩点。"),
    )
    else -> ServicePreview(
        title = "教务服务",
        subtitle = "统一教务服务 · 即将开放",
        lines = listOf("该功能即将接入教务系统。", "教务通知已可在「消息」页查看。"),
    )
}
