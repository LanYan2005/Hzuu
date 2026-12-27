package com.hzuu.hzu_timetable.ui

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.widget.Toast
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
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
import androidx.compose.material.icons.automirrored.filled.Logout
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material.icons.filled.CalendarViewWeek
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.ChatBubbleOutline
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.EventNote
import androidx.compose.material.icons.filled.FactCheck
import androidx.compose.material.icons.filled.MeetingRoom
import androidx.compose.material.icons.filled.Palette
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.School
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.hzuu.hzu_timetable.R
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.ui.theme.CampusMonoFont
import com.hzuu.hzu_timetable.ui.theme.campusPalette

private const val AUTHOR_QQ = "3410310034"

private data class ServiceTile(
    val id: String,
    val title: String,
    val subtitle: String,
    val icon: ImageVector,
    val bg: Color,
    val fg: Color,
    val fullWidth: Boolean = false,
    val openTimetable: Boolean = false,
    val openNotices: Boolean = false,
    val openGrades: Boolean = false,
    val openExams: Boolean = false,
    val openEmptyRooms: Boolean = false,
    val openEval: Boolean = false,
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
    onOpenEval: () -> Unit,
    onOpenThemePicker: () -> Unit,
    onSignOut: () -> Unit,
) {
    var week by remember { mutableStateOf<TimetableWeek?>(null) }
    var noticeTotal by remember { mutableStateOf<Int?>(null) }
    var gradeHint by remember { mutableStateOf<String?>(null) }
    var evalHint by remember { mutableStateOf<String?>(null) }
    var latestGradeTitle by remember { mutableStateOf<String?>(null) }
    var latestGradeBody by remember { mutableStateOf<String?>(null) }
    var examHint by remember { mutableStateOf<String?>(null) }
    var nextExamTitle by remember { mutableStateOf<String?>(null) }
    var nextExamBody by remember { mutableStateOf<String?>(null) }
    var nextExamChip by remember { mutableStateOf<String?>(null) }
    var loading by remember { mutableStateOf(true) }
    var preview by remember { mutableStateOf<ServicePreview?>(null) }
    var showLogout by remember { mutableStateOf(false) }
    var showFeedback by remember { mutableStateOf(false) }
    val context = LocalContext.current
    val c = campusPalette()
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val surfaceLow = c.surfaceLow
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
                val latest = grades.scored.firstOrNull()
                if (latest != null) {
                    latestGradeTitle = "${latest.courseName} · 成绩已发布"
                    val score = latest.scoreText.ifBlank {
                        latest.scoreValue?.let { String.format("%.0f", it) } ?: "—"
                    }
                    latestGradeBody = "总评 $score 分"
                } else {
                    latestGradeTitle = null
                    latestGradeBody = null
                }
            }
        runCatching { repository.fetchExams(previousYear = false) }
            .onSuccess { exams ->
                val upcoming = exams.upcoming()
                examHint = when {
                    exams.items.isEmpty() -> "本学期暂未发布"
                    upcoming.isNotEmpty() -> "近期 ${upcoming.size} 场安排"
                    else -> "共 ${exams.items.size} 场"
                }
                val next = upcoming.firstOrNull()
                if (next != null) {
                    nextExamTitle = "${next.courseName} · 考试"
                    nextExamBody = listOf(next.rawTime, next.place)
                        .filter { it.isNotBlank() }
                        .joinToString(" · ")
                    val days = next.startAt?.let {
                        java.time.Duration.between(
                            java.time.LocalDateTime.now(),
                            it,
                        ).toDays()
                    }
                    nextExamChip = when {
                        days == null -> "待定"
                        days < 0L -> "已结束"
                        days == 0L -> "今天"
                        days == 1L -> "明天"
                        else -> "${days}天后"
                    }
                } else {
                    nextExamTitle = null
                    nextExamBody = null
                    nextExamChip = null
                }
            }
        runCatching { repository.fetchEvalPage() }
            .onSuccess { eval ->
                evalHint = "未评 ${eval.stats.pending} · 已提交 ${eval.stats.submitted}"
            }
            .onFailure { evalHint = null }
        loading = false
    }

    val nowMin = rememberNowMinutes()
    val todayLessons = remember(week) { todayLessonsOf(week) }
    val ongoing = remember(todayLessons, nowMin) { currentLesson(todayLessons, nowMin) }
    val next = remember(todayLessons, nowMin) { nextUpcomingLesson(todayLessons, nowMin) }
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
            bg = c.tileEmerald,
            fg = c.onTileEmerald,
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
            subtitle = "自习室实时查询",
            icon = Icons.Filled.MeetingRoom,
            bg = c.tileSage,
            fg = c.onTileSage,
            openEmptyRooms = true,
        ),
        ServiceTile(
            id = "eval",
            title = "学生评教",
            subtitle = evalHint ?: "教学评价与提交",
            icon = Icons.Filled.FactCheck,
            bg = c.tileStone,
            fg = c.onTileStone,
            openEval = true,
        ),
        ServiceTile(
            id = "notices",
            title = "教务通知",
            subtitle = noticeTotal?.let {
                if (it > 0) "$it 条最新校内公告与选课提醒" else "暂无公告"
            } ?: "最新校园公告",
            icon = Icons.Filled.Campaign,
            bg = surfaceLowest,
            fg = ink,
            fullWidth = true,
            openNotices = true,
        ),
    )

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(paper),
    ) {
        // Stitch `_4` sticky header
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .background(surfaceLowest)
                .border(1.dp, outline.copy(alpha = 0.55f))
                .padding(horizontal = 16.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Image(
                painter = painterResource(R.drawable.ic_launcher_source),
                contentDescription = null,
                modifier = Modifier
                    .size(40.dp)
                    .clip(CircleShape)
                    .border(1.dp, outline.copy(alpha = 0.6f), CircleShape),
            )
            Spacer(Modifier.width(10.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    "${repository.termLabel} · 第 ${repository.referenceWeek} 周",
                    color = muted,
                    style = MaterialTheme.typography.labelMedium,
                    maxLines = 1,
                )
                Text(
                    "贺州学院",
                    style = MaterialTheme.typography.headlineLarge,
                    color = ink,
                )
            }
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(surfaceLow)
                    .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(999.dp))
                    .padding(horizontal = 8.dp, vertical = 5.dp),
            ) {
                Icon(
                    Icons.Filled.Person,
                    contentDescription = null,
                    tint = c.primary,
                    modifier = Modifier.size(16.dp),
                )
                Spacer(Modifier.width(4.dp))
                Text(
                    badge,
                    color = ink,
                    style = MaterialTheme.typography.labelMedium,
                    maxLines = 1,
                )
            }
            Spacer(Modifier.width(6.dp))
            IconButton(
                onClick = onOpenThemePicker,
                modifier = Modifier
                    .size(32.dp)
                    .clip(CircleShape)
                    .background(surfaceLow)
                    .border(1.dp, outline.copy(alpha = 0.55f), CircleShape),
            ) {
                Icon(
                    Icons.Filled.Palette,
                    contentDescription = "主题色",
                    tint = c.primary,
                    modifier = Modifier.size(18.dp),
                )
            }
            Spacer(Modifier.width(6.dp))
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(surfaceLow)
                    .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(999.dp))
                    .clickable { showLogout = true }
                    .padding(horizontal = 8.dp, vertical = 5.dp),
            ) {
                Icon(
                    Icons.AutoMirrored.Filled.Logout,
                    contentDescription = null,
                    tint = muted,
                    modifier = Modifier.size(15.dp),
                )
                Spacer(Modifier.width(3.dp))
                Text("退出", color = muted, style = MaterialTheme.typography.labelSmall)
            }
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
                    .padding(horizontal = 16.dp, vertical = 16.dp),
                verticalArrangement = Arrangement.spacedBy(24.dp),
            ) {
                val cardMeta: String
                val cardTitle: String
                val cardBody: String
                when {
                    ongoing != null -> {
                        cardMeta = "正在上课 · ${ongoing.startsAt}–${ongoing.endsAt}"
                        cardTitle = ongoing.name
                        cardBody = "${ongoing.place} · ${ongoing.teacher}"
                    }
                    next != null -> {
                        cardMeta = "今日下节 · ${next.startsAt}"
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
                            style = MaterialTheme.typography.labelLarge,
                            modifier = Modifier.weight(1f),
                        )
                        Text(
                            "进入课表",
                            color = Color.White.copy(alpha = 0.95f),
                            style = MaterialTheme.typography.labelSmall,
                        )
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
                        style = MaterialTheme.typography.headlineMedium,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        cardBody,
                        color = Color.White.copy(alpha = 0.9f),
                        style = MaterialTheme.typography.bodySmall,
                    )
                }

                Column {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            "教务与校园服务",
                            color = ink,
                            style = MaterialTheme.typography.titleMedium,
                            modifier = Modifier.weight(1f),
                        )
                        Text(
                            "点击进入对应功能",
                            color = muted,
                            style = MaterialTheme.typography.labelMedium,
                        )
                    }
                    Spacer(Modifier.height(12.dp))
                    val gridTiles = tiles.filter { !it.fullWidth }
                    gridTiles.chunked(2).forEach { row ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(12.dp),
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
                                            tile.openEval -> onOpenEval()
                                            else -> preview = previewOf(tile.id)
                                        }
                                    },
                                )
                            }
                            if (row.size == 1) Spacer(Modifier.weight(1f))
                        }
                        Spacer(Modifier.height(12.dp))
                    }
                    tiles.filter { it.fullWidth }.forEach { tile ->
                        NoticesWideTile(
                            tile = tile,
                            outline = outline,
                            surface = surfaceLowest,
                            surfaceIcon = c.surfaceContainer,
                            onClick = onOpenNotices,
                        )
                    }
                }

                Column {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            "日程与考务提醒",
                            color = ink,
                            style = MaterialTheme.typography.titleMedium,
                            modifier = Modifier.weight(1f),
                        )
                        Text(
                            "来自课表与考试安排",
                            color = muted,
                            style = MaterialTheme.typography.labelMedium,
                        )
                    }
                    Spacer(Modifier.height(12.dp))
                    if (nextExamTitle != null) {
                        ReminderRow(
                            title = nextExamTitle!!,
                            body = nextExamBody ?: "查看考试安排",
                            chip = nextExamChip ?: "考试",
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
                    if (latestGradeTitle != null) {
                        ReminderRow(
                            title = latestGradeTitle!!,
                            body = latestGradeBody ?: "查看成绩",
                            chip = "已出分",
                            chipBg = c.tileEmerald,
                            chipFg = c.onTileEmerald,
                            surface = surfaceLowest,
                            outline = outline,
                            ink = ink,
                            muted = muted,
                            onClick = onOpenGrades,
                        )
                        Spacer(Modifier.height(8.dp))
                    }
                    ReminderRow(
                        title = todayStatusTitle(todayLessons, nowMin),
                        body = todaySummaryLine(todayLessons, nowMin),
                        chip = todayStatusChip(todayLessons, nowMin),
                        chipBg = if (ongoing != null || next != null) c.tileAmber else c.badgeBg,
                        chipFg = if (ongoing != null || next != null) c.onTileAmber else c.badgeFg,
                        surface = surfaceLowest,
                        outline = outline,
                        ink = ink,
                        muted = muted,
                        onClick = onOpenTimetable,
                    )
                }

                // 联系作者 · 意见反馈
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(surfaceLow)
                        .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
                        .clickable { showFeedback = true }
                        .padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Box(
                        modifier = Modifier
                            .size(36.dp)
                            .clip(CircleShape)
                            .background(surfaceLowest)
                            .border(1.dp, outline.copy(alpha = 0.55f), CircleShape),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            Icons.Filled.ChatBubbleOutline,
                            contentDescription = null,
                            tint = c.primary,
                            modifier = Modifier.size(18.dp),
                        )
                    }
                    Spacer(Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            "联系作者 · 意见反馈",
                            color = ink,
                            style = MaterialTheme.typography.titleSmall,
                        )
                        Spacer(Modifier.height(3.dp))
                        Text(
                            "作者 QQ：$AUTHOR_QQ",
                            color = muted,
                            style = MaterialTheme.typography.bodySmall,
                        )
                    }
                    Icon(
                        Icons.Filled.ChevronRight,
                        contentDescription = null,
                        tint = muted,
                        modifier = Modifier.size(20.dp),
                    )
                }
                Spacer(Modifier.height(8.dp))
            }
        }
    }

    if (showLogout) {
        AlertDialog(
            onDismissRequest = { showLogout = false },
            containerColor = surfaceLowest,
            title = {
                Text(
                    "退出当前账号？",
                    style = MaterialTheme.typography.headlineMedium,
                    color = ink,
                )
            },
            text = {
                Text(
                    "退出后将返回统一身份认证登录页。",
                    style = MaterialTheme.typography.bodyMedium,
                    color = muted,
                )
            },
            dismissButton = {
                TextButton(onClick = { showLogout = false }) {
                    Text("取消", color = ink, fontWeight = FontWeight.SemiBold)
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        showLogout = false
                        onSignOut()
                    },
                ) {
                    Text("确认退出", color = c.danger, fontWeight = FontWeight.SemiBold)
                }
            },
        )
    }

    if (showFeedback) {
        AlertDialog(
            onDismissRequest = { showFeedback = false },
            containerColor = surfaceLowest,
            title = {
                Column {
                    Text(
                        "联系作者 · 意见反馈",
                        style = MaterialTheme.typography.headlineMedium,
                        color = ink,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "使用中有任何建议或 Bug，欢迎随时反馈",
                        style = MaterialTheme.typography.bodySmall,
                        color = muted,
                    )
                }
            },
            text = {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(surfaceLow)
                        .padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            "作者 QQ 号",
                            style = MaterialTheme.typography.labelSmall,
                            color = muted,
                        )
                        Spacer(Modifier.height(4.dp))
                        Text(
                            AUTHOR_QQ,
                            style = MaterialTheme.typography.titleMedium.copy(
                                fontFamily = CampusMonoFont,
                            ),
                            color = ink,
                        )
                    }
                    Text(
                        "复制",
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(c.tileEmerald)
                            .clickable {
                                copyQq(context)
                                Toast.makeText(context, "已复制 QQ 号", Toast.LENGTH_SHORT).show()
                            }
                            .padding(horizontal = 14.dp, vertical = 6.dp),
                        color = c.onTileEmerald,
                        style = MaterialTheme.typography.labelLarge,
                    )
                }
            },
            confirmButton = {
                TextButton(onClick = { showFeedback = false }) {
                    Text("知道了", color = c.primary, fontWeight = FontWeight.SemiBold)
                }
            },
        )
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
                Text(data.title, style = MaterialTheme.typography.headlineMedium, color = ink)
                Spacer(Modifier.height(4.dp))
                Text(data.subtitle, color = muted, style = MaterialTheme.typography.bodySmall)
                Spacer(Modifier.height(14.dp))
                data.lines.forEach { line ->
                    Text(
                        line,
                        color = ink,
                        style = MaterialTheme.typography.bodyMedium,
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

private fun copyQq(context: Context) {
    val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    cm.setPrimaryClip(ClipData.newPlainText("作者QQ", AUTHOR_QQ))
}

@Composable
private fun NoticesWideTile(
    tile: ServiceTile,
    outline: Color,
    surface: Color,
    surfaceIcon: Color,
    onClick: () -> Unit,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(surface)
            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .padding(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            modifier = Modifier
                .size(36.dp)
                .clip(CircleShape)
                .background(surfaceIcon),
            contentAlignment = Alignment.Center,
        ) {
            Icon(tile.icon, null, tint = tile.fg, modifier = Modifier.size(20.dp))
        }
        Spacer(Modifier.width(12.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(tile.title, color = tile.fg, style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(3.dp))
            Text(
                tile.subtitle,
                color = campusPalette().muted,
                style = MaterialTheme.typography.bodySmall,
            )
        }
        Icon(
            Icons.Filled.ChevronRight,
            contentDescription = null,
            tint = campusPalette().muted,
            modifier = Modifier.size(20.dp),
        )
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
    val iconWell = if (dark) palette.surfaceHigh else Color.White.copy(alpha = 0.85f)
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
                Icon(tile.icon, null, tint = tile.fg, modifier = Modifier.size(20.dp))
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
            Text(tile.title, color = tile.fg, style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(2.dp))
            Text(
                tile.subtitle,
                color = tile.fg.copy(alpha = 0.8f),
                style = MaterialTheme.typography.bodySmall,
            )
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
            Text(title, color = ink, style = MaterialTheme.typography.titleSmall)
            Spacer(Modifier.height(4.dp))
            Text(body, color = muted, style = MaterialTheme.typography.bodySmall)
        }
        Text(
            chip,
            modifier = Modifier
                .clip(RoundedCornerShape(999.dp))
                .background(chipBg)
                .padding(horizontal = 8.dp, vertical = 4.dp),
            color = chipFg,
            style = MaterialTheme.typography.labelSmall,
        )
    }
}

private fun previewOf(id: String): ServicePreview = when (id) {
    else -> ServicePreview(
        title = "教务服务",
        subtitle = "统一教务服务 · 即将开放",
        lines = listOf("该功能即将接入教务系统。"),
    )
}
