package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Schedule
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
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import com.hzuu.hzu_timetable.data.model.AuthException
import com.hzuu.hzu_timetable.data.model.Lesson
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.data.model.PeriodAxis
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import com.hzuu.hzu_timetable.ui.theme.CoursePalette
import java.time.LocalDate

private enum class TimetablePane { Week, Today, Courses }

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TimetableScreen(
    repository: TimetableRepository,
    onBack: (() -> Unit)? = null,
    onSignOut: () -> Unit,
) {
    var weekIndex by remember { mutableIntStateOf(repository.referenceWeek) }
    var week by remember { mutableStateOf<TimetableWeek?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var authExpired by remember { mutableStateOf(false) }
    var selected by remember { mutableStateOf<Pair<Lesson, Int>?>(null) }
    var pane by remember { mutableStateOf(TimetablePane.Week) }
    var showWeekPicker by remember { mutableStateOf(false) }
    var showAddCourse by remember { mutableStateOf(false) }
    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val surfaceLow = c.surfaceLow
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant

    LaunchedEffect(weekIndex, repository) {
        loading = true
        error = null
        authExpired = false
        try {
            week = repository.fetchWeek(weekIndex)
        } catch (e: AuthException) {
            error = e.message
            authExpired = e.message?.contains("登录状态已失效") == true ||
                e.message?.contains("登录会话已过期") == true ||
                e.message?.contains("未认证") == true
        } catch (_: Exception) {
            error = "请检查网络连接，或稍后再试。"
        } finally {
            loading = false
        }
    }

    val data = week
    val isThisWeek = weekIndex == repository.referenceWeek
    val headerTitle = when (pane) {
        TimetablePane.Week -> "第 $weekIndex 周"
        TimetablePane.Today -> "今日日程"
        TimetablePane.Courses -> "全部课程"
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(paper),
    ) {
        // Stitch weekly-schedule compact header
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(if (dark) c.surfaceLow else surfaceLowest)
                .border(1.dp, outline.copy(alpha = if (dark) 0.6f else 0.55f))
                .padding(horizontal = 16.dp, vertical = 8.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (onBack != null) {
                    RoundIconBtn(
                        onClick = onBack,
                        enabled = true,
                        outline = outline,
                        surface = if (dark) c.surfaceContainer else surfaceLow,
                    ) {
                        Icon(
                            Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = "返回",
                            tint = ink,
                            modifier = Modifier.size(18.dp),
                        )
                    }
                    Spacer(Modifier.width(8.dp))
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        "${repository.termLabel} · 贺州学院",
                        color = muted,
                        fontSize = 12.sp,
                        maxLines = 1,
                        lineHeight = 13.sp,
                    )
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier
                            .padding(top = 4.dp)
                            .clickable(
                                enabled = pane == TimetablePane.Week,
                                onClick = { showWeekPicker = true },
                            ),
                    ) {
                        Text(
                            text = headerTitle,
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold,
                            color = ink,
                            lineHeight = 24.sp,
                        )
                        if (pane == TimetablePane.Week) {
                            Spacer(Modifier.width(6.dp))
                            Text(
                                text = if (isThisWeek) "本周" else "非本周",
                                modifier = Modifier
                                    .clip(RoundedCornerShape(999.dp))
                                    .background(
                                        if (isThisWeek) c.tileEmerald else c.surfaceContainer,
                                    )
                                    .padding(horizontal = 8.dp, vertical = 2.dp),
                                color = if (isThisWeek) c.onTileEmerald else muted,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Medium,
                                lineHeight = 13.sp,
                            )
                            Icon(
                                Icons.Filled.ExpandMore,
                                contentDescription = "选择周次",
                                tint = muted,
                                modifier = Modifier.size(18.dp),
                            )
                        }
                    }
                }
                if (pane == TimetablePane.Week) {
                    RoundIconBtn(
                        onClick = { if (weekIndex > 1) weekIndex -= 1 },
                        enabled = weekIndex > 1 && !loading,
                        outline = outline,
                        surface = if (dark) c.surfaceContainer else surfaceLow,
                    ) {
                        Icon(
                            Icons.AutoMirrored.Filled.KeyboardArrowLeft,
                            contentDescription = "上一周",
                            tint = ink,
                        )
                    }
                    Spacer(Modifier.width(4.dp))
                    RoundIconBtn(
                        onClick = { if (weekIndex < repository.weekCount) weekIndex += 1 },
                        enabled = weekIndex < repository.weekCount && !loading,
                        outline = outline,
                        surface = if (dark) c.surfaceContainer else surfaceLow,
                    ) {
                        Icon(
                            Icons.AutoMirrored.Filled.KeyboardArrowRight,
                            contentDescription = "下一周",
                            tint = ink,
                        )
                    }
                }
                if (pane == TimetablePane.Courses) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(c.primaryFill)
                            .clickable { showAddCourse = true }
                            .padding(horizontal = 12.dp, vertical = 8.dp),
                    ) {
                        Icon(
                            Icons.Filled.Add,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(18.dp),
                        )
                        Spacer(Modifier.width(4.dp))
                        Text(
                            "添加",
                            color = Color.White,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                    }
                }
            }

            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(999.dp))
                    .background(if (dark) c.surfaceContainer else surfaceLow)
                    .border(1.dp, outline.copy(alpha = if (dark) 0.6f else 0.55f), RoundedCornerShape(999.dp))
                    .padding(2.dp),
            ) {
                SegmentTab(
                    label = "周课表",
                    selected = pane == TimetablePane.Week,
                    modifier = Modifier.weight(1f),
                    onClick = { pane = TimetablePane.Week },
                )
                SegmentTab(
                    label = "今日日程",
                    selected = pane == TimetablePane.Today,
                    modifier = Modifier.weight(1f),
                    onClick = { pane = TimetablePane.Today },
                )
                SegmentTab(
                    label = "全部课程",
                    selected = pane == TimetablePane.Courses,
                    modifier = Modifier.weight(1f),
                    onClick = { pane = TimetablePane.Courses },
                )
            }
        }

        Box(modifier = Modifier.weight(1f).fillMaxWidth()) {
            when (pane) {
                TimetablePane.Today -> {
                    TodayScreen(
                        repository = repository,
                        onSignOut = onSignOut,
                        embedded = true,
                    )
                }
                TimetablePane.Courses -> {
                    CoursesScreen(
                        repository = repository,
                        onSignOut = onSignOut,
                        embedded = true,
                    )
                }
                TimetablePane.Week -> when {
                    loading && data == null -> {
                        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                CircularProgressIndicator(color = c.primary)
                                Spacer(Modifier.height(12.dp))
                                Text("正在读取课表…", color = muted, fontSize = 13.sp)
                            }
                        }
                    }
                    error != null && data == null -> {
                        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                Text(error ?: "课表暂未加载", color = muted)
                                Spacer(Modifier.height(12.dp))
                                if (authExpired) {
                                    TextButton(onClick = onSignOut) { Text("重新登录") }
                                } else {
                                    TextButton(onClick = { weekIndex = weekIndex }) { Text("重试") }
                                }
                            }
                        }
                    }
                    data != null -> {
                        QingTongWeekGrid(
                            week = data,
                            periodCount = PeriodAxis.COUNT,
                            dark = dark,
                            ink = ink,
                            muted = muted,
                            outline = outline,
                            modifier = Modifier
                                .fillMaxSize()
                                .padding(horizontal = 4.dp, vertical = 4.dp),
                            onLessonClick = { lesson, day -> selected = lesson to day },
                        )
                    }
                }
            }
        }
    }

    if (showWeekPicker) {
        WeekPickerDialog(
            weekCount = repository.weekCount,
            current = weekIndex,
            reference = repository.referenceWeek,
            ink = ink,
            muted = muted,
            outline = outline,
            surface = surfaceLowest,
            surfaceLow = surfaceLow,
            onSelect = {
                weekIndex = it
                showWeekPicker = false
            },
            onDismiss = { showWeekPicker = false },
        )
    }

    selected?.let { (lesson, day) ->
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        val weekday = listOf("周一", "周二", "周三", "周四", "周五", "周六", "周日")
            .getOrElse(day) { "周${day + 1}" }
        ModalBottomSheet(
            onDismissRequest = { selected = null },
            sheetState = sheetState,
            containerColor = surfaceLowest,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        ) {
            Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 8.dp)) {
                Row(verticalAlignment = Alignment.Top) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            lesson.name,
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold,
                            color = ink,
                        )
                        Spacer(Modifier.height(4.dp))
                        Text(
                            buildString {
                                if (lesson.practice) append("实践课 · ")
                                append(lesson.periods)
                                if (!lesson.weeksLabel.isNullOrBlank()) {
                                    append(" · ")
                                    append(lesson.weeksLabel)
                                }
                            },
                            color = muted,
                            fontSize = 13.sp,
                        )
                    }
                    IconButton(onClick = { selected = null }) {
                        Icon(Icons.Filled.Close, contentDescription = "关闭", tint = muted)
                    }
                }
                Spacer(Modifier.height(12.dp))
                DetailCard(
                    icon = Icons.Filled.Schedule,
                    label = "上课时间",
                    value = "$weekday ${lesson.periods} · ${lesson.startsAt}–${lesson.endsAt}",
                    surface = surfaceLow,
                    ink = ink,
                    muted = muted,
                )
                Spacer(Modifier.height(8.dp))
                DetailCard(
                    icon = Icons.Filled.LocationOn,
                    label = "上课地点",
                    value = lesson.place.ifBlank { "待定" },
                    surface = surfaceLow,
                    ink = ink,
                    muted = muted,
                )
                Spacer(Modifier.height(8.dp))
                DetailCard(
                    icon = Icons.Filled.Person,
                    label = "任课教师",
                    value = lesson.teacher.ifBlank { "待定" },
                    surface = surfaceLow,
                    ink = ink,
                    muted = muted,
                )
                Spacer(Modifier.height(16.dp))
                Box(
                    modifier = Modifier
                        .align(Alignment.End)
                        .clip(RoundedCornerShape(999.dp))
                        .background(c.primaryFill)
                        .clickable { selected = null }
                        .padding(horizontal = 20.dp, vertical = 10.dp),
                ) {
                    Text("知道了", color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                }
                Spacer(Modifier.height(20.dp))
            }
        }
    }

    if (showAddCourse) {
        AddCourseDialog(
            onDismiss = { showAddCourse = false },
            onConfirm = { showAddCourse = false },
        )
    }
}

@Composable
private fun SegmentTab(
    label: String,
    selected: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val c = campusPalette()
    // 浅色：primary；深色：primaryContainer（对齐 Stitch 稿）
    val selectedBg = if (c.isDark) c.primaryContainer else c.primary
    val selectedFg = Color.White

    Box(
        modifier = modifier
            .clip(RoundedCornerShape(999.dp))
            .background(if (selected) selectedBg else Color.Transparent)
            .clickable(onClick = onClick)
            .padding(vertical = 4.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            label,
            color = if (selected) selectedFg else c.muted,
            fontSize = 12.sp,
            fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
            lineHeight = 14.sp,
        )
    }
}

@Composable
private fun WeekPickerDialog(
    weekCount: Int,
    current: Int,
    reference: Int,
    ink: Color,
    muted: Color,
    outline: Color,
    surface: Color,
    surfaceLow: Color,
    onSelect: (Int) -> Unit,
    onDismiss: () -> Unit,
) {
    val c = campusPalette()

    Dialog(onDismissRequest = onDismiss) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(16.dp))
                .background(surface)
                .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(16.dp))
                .padding(16.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    "选择周次",
                    fontSize = 18.sp,
                    fontWeight = FontWeight.Bold,
                    color = ink,
                    modifier = Modifier.weight(1f),
                )
                IconButton(onClick = onDismiss, modifier = Modifier.size(32.dp)) {
                    Icon(Icons.Filled.Close, contentDescription = "关闭", tint = muted)
                }
            }
            Spacer(Modifier.height(12.dp))
            val rows = (1..weekCount).chunked(4)
            rows.forEach { row ->
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    row.forEach { w ->
                        val selected = w == current
                        val isRef = w == reference
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(10.dp))
                                .background(
                                    when {
                                        selected -> c.primaryFill
                                        else -> surfaceLow
                                    },
                                )
                                .border(
                                    1.dp,
                                    if (selected) c.primaryFill else outline.copy(alpha = 0.45f),
                                    RoundedCornerShape(10.dp),
                                )
                                .clickable { onSelect(w) }
                                .padding(vertical = 12.dp),
                            contentAlignment = Alignment.Center,
                        ) {
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                Text(
                                    "第${w}周",
                                    color = if (selected) Color.White else ink,
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                if (isRef) {
                                    Text(
                                        "本周",
                                        color = if (selected) Color.White.copy(alpha = 0.85f) else c.primary,
                                        fontSize = 10.sp,
                                    )
                                }
                            }
                        }
                    }
                    repeat(4 - row.size) {
                        Spacer(Modifier.weight(1f))
                    }
                }
                Spacer(Modifier.height(8.dp))
            }
        }
    }
}

@Composable
private fun RoundIconBtn(
    onClick: () -> Unit,
    enabled: Boolean,
    outline: Color,
    surface: Color,
    content: @Composable () -> Unit,
) {
    Box(
        modifier = Modifier
            .size(32.dp)
            .clip(CircleShape)
            .background(surface)
            .border(1.dp, outline.copy(alpha = 0.45f), CircleShape)
            .clickable(enabled = enabled, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) { content() }
}

@Composable
private fun DetailCard(
    icon: ImageVector,
    label: String,
    value: String,
    surface: Color,
    ink: Color,
    muted: Color,
) {
    val c = campusPalette()

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(surface)
            .padding(12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(icon, contentDescription = null, tint = c.primary, modifier = Modifier.size(22.dp))
        Spacer(Modifier.width(12.dp))
        Column {
            Text(label, color = muted, fontSize = 11.sp)
            Spacer(Modifier.height(2.dp))
            Text(value, color = ink, fontSize = 14.sp, fontWeight = FontWeight.Medium)
        }
    }
}

@Composable
private fun QingTongWeekGrid(
    week: TimetableWeek,
    periodCount: Int,
    dark: Boolean,
    ink: Color,
    muted: Color,
    outline: Color,
    modifier: Modifier = Modifier,
    onLessonClick: (Lesson, Int) -> Unit,
) {
    val c = campusPalette()

    val weekdayLabels = listOf("一", "二", "三", "四", "五", "六", "日")
    val dayCount = 7
    val timeCol = 36.dp
    val gap = 2.dp
    val today = LocalDate.now()
    val todayIndex = (0 until dayCount).firstOrNull { week.dateAt(it) == today } ?: -1
    val monthLabel = "${week.monday.monthValue}月"
    val todayHeaderBg = if (dark) c.primaryContainer else c.primary
    val todayColBg = if (dark) {
        c.surfaceVariant.copy(alpha = 0.25f)
    } else {
        c.surfaceVariant.copy(alpha = 0.35f)
    }

    Column(modifier = modifier.fillMaxSize()) {
        // 7-Day weekday strip
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(gap),
        ) {
            Box(
                modifier = Modifier.width(timeCol),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    monthLabel,
                    fontFamily = FontFamily.Monospace,
                    fontSize = 12.sp,
                    color = muted,
                    lineHeight = 13.sp,
                )
            }
            for (d in 0 until dayCount) {
                val date = week.dateAt(d)
                val isToday = d == todayIndex
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(6.dp))
                        .background(if (isToday) todayHeaderBg else Color.Transparent)
                        .padding(vertical = 2.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Text(
                        weekdayLabels[d],
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = if (isToday) Color.White else muted,
                        lineHeight = 13.sp,
                    )
                    Text(
                        "%02d".format(date.dayOfMonth),
                        fontFamily = FontFamily.Monospace,
                        fontSize = 12.sp,
                        color = if (isToday) Color.White.copy(alpha = 0.95f) else muted,
                        lineHeight = 13.sp,
                    )
                }
            }
        }

        Spacer(Modifier.height(4.dp))

        // 12 equal rows fitting remaining viewport (Stitch: flex-1 grid)
        BoxWithConstraints(
            modifier = Modifier
                .weight(1f)
                .fillMaxWidth(),
        ) {
            val rowHeight = maxHeight / periodCount
            val dayWidth = (maxWidth - timeCol - gap * dayCount) / dayCount

            Row(
                modifier = Modifier.fillMaxSize(),
                horizontalArrangement = Arrangement.spacedBy(gap),
            ) {
                Column(modifier = Modifier.width(timeCol).fillMaxHeight()) {
                    for (p in 1..periodCount) {
                        val evening = PeriodAxis.isEvening(p)
                        val start = PeriodAxis.starts.getOrElse(p - 1) { "" }
                        val end = PeriodAxis.ends.getOrElse(p - 1) { "" }
                        val strongDivider = p == 5 || p == 9
                        Column(
                            modifier = Modifier
                                .height(rowHeight)
                                .fillMaxWidth()
                                .border(
                                    width = if (p < periodCount) 0.5.dp else 0.dp,
                                    color = outline.copy(
                                        alpha = when {
                                            !strongDivider && p < periodCount -> if (dark) 0.35f else 0.5f
                                            strongDivider -> if (dark) 0.7f else 1f
                                            else -> 0f
                                        },
                                    ),
                                ),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.Center,
                        ) {
                            Text(
                                "$p",
                                fontFamily = FontFamily.Monospace,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Medium,
                                color = if (evening) c.primary else ink,
                                lineHeight = 13.sp,
                            )
                            Text(
                                start,
                                fontFamily = FontFamily.Monospace,
                                fontSize = 10.sp,
                                color = muted,
                                lineHeight = 11.sp,
                            )
                            Text(
                                end,
                                fontFamily = FontFamily.Monospace,
                                fontSize = 10.sp,
                                color = muted.copy(alpha = 0.75f),
                                lineHeight = 11.sp,
                            )
                        }
                    }
                }

                for (d in 0 until dayCount) {
                    val isToday = d == todayIndex
                    Box(
                        modifier = Modifier
                            .width(dayWidth)
                            .fillMaxHeight()
                            .then(
                                if (isToday) {
                                    Modifier
                                        .clip(RoundedCornerShape(6.dp))
                                        .background(todayColBg)
                                } else {
                                    Modifier
                                },
                            ),
                    ) {
                        for (lesson in week.lessonsAt(d)) {
                            if (lesson.firstPeriod > periodCount) continue
                            val startIdx = (lesson.firstPeriod - 1).coerceAtLeast(0)
                            val endIdx = lesson.lastPeriod.coerceAtMost(periodCount)
                            val span = (endIdx - startIdx).coerceAtLeast(1)
                            val (bg, fg) = CoursePalette.tileOf(lesson.name, dark)
                            Column(
                                modifier = Modifier
                                    .padding(top = rowHeight * startIdx)
                                    .height((rowHeight * span - gap).coerceAtLeast(0.dp))
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(6.dp))
                                    .background(bg)
                                    .border(
                                        1.dp,
                                        outline.copy(alpha = if (dark) 0.5f else 0.6f),
                                        RoundedCornerShape(6.dp),
                                    )
                                    .clickable { onLessonClick(lesson, d) }
                                    .padding(4.dp),
                                verticalArrangement = Arrangement.SpaceBetween,
                            ) {
                                Text(
                                    lesson.name,
                                    color = fg,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    maxLines = if (span >= 2) 3 else 2,
                                    overflow = TextOverflow.Ellipsis,
                                    lineHeight = 13.sp,
                                )
                                Column {
                                    Text(
                                        lesson.place,
                                        color = fg,
                                        fontSize = 12.sp,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                        lineHeight = 13.sp,
                                    )
                                    Text(
                                        lesson.teacher,
                                        color = fg.copy(alpha = 0.8f),
                                        fontSize = 12.sp,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                        lineHeight = 13.sp,
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

