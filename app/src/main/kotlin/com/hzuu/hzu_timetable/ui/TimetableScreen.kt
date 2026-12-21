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
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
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
    val periodCount = remember(data) {
        var max = PeriodAxis.COUNT
        data?.lessonsByDay?.values?.forEach { list ->
            list.forEach { if (it.lastPeriod > max) max = it.lastPeriod }
        }
        max.coerceAtLeast(PeriodAxis.COUNT)
    }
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
        // Stitch _1 / _2 / _3 shared header
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(surfaceLowest)
                .border(1.dp, outline.copy(alpha = 0.55f))
                .padding(horizontal = 16.dp, vertical = 10.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (onBack != null) {
                    RoundIconBtn(
                        onClick = onBack,
                        enabled = true,
                        outline = outline,
                        surface = surfaceLow,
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
                        fontSize = 11.sp,
                        maxLines = 1,
                    )
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.clickable(
                            enabled = pane == TimetablePane.Week,
                            onClick = { showWeekPicker = true },
                        ),
                    ) {
                        Text(
                            text = headerTitle,
                            fontSize = 22.sp,
                            fontWeight = FontWeight.Bold,
                            color = ink,
                            letterSpacing = (-0.25).sp,
                        )
                        if (pane == TimetablePane.Week && isThisWeek) {
                            Spacer(Modifier.width(6.dp))
                            Text(
                                text = "本周",
                                modifier = Modifier
                                    .clip(RoundedCornerShape(999.dp))
                                    .background(c.badgeBg)
                                    .padding(horizontal = 8.dp, vertical = 2.dp),
                                color = c.badgeFg,
                                fontSize = 10.sp,
                                fontWeight = FontWeight.Medium,
                            )
                        }
                        if (pane == TimetablePane.Week) {
                            Icon(
                                Icons.Filled.ExpandMore,
                                contentDescription = "选择周次",
                                tint = muted,
                                modifier = Modifier.size(20.dp),
                            )
                        }
                    }
                }
                if (pane == TimetablePane.Week) {
                    RoundIconBtn(
                        onClick = { if (weekIndex > 1) weekIndex -= 1 },
                        enabled = weekIndex > 1 && !loading,
                        outline = outline,
                        surface = surfaceLow,
                    ) {
                        Icon(
                            Icons.AutoMirrored.Filled.KeyboardArrowLeft,
                            contentDescription = "上一周",
                            tint = ink,
                        )
                    }
                    Spacer(Modifier.width(6.dp))
                    RoundIconBtn(
                        onClick = { if (weekIndex < repository.weekCount) weekIndex += 1 },
                        enabled = weekIndex < repository.weekCount && !loading,
                        outline = outline,
                        surface = surfaceLow,
                    ) {
                        Icon(
                            Icons.AutoMirrored.Filled.KeyboardArrowRight,
                            contentDescription = "下一周",
                            tint = ink,
                        )
                    }
                }
            }

            Spacer(Modifier.height(10.dp))
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(999.dp))
                    .background(surfaceLow)
                    .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(999.dp))
                    .padding(3.dp),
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
                        val scroll = rememberScrollState()
                        Column(
                            modifier = Modifier
                                .fillMaxSize()
                                .verticalScroll(scroll)
                                .padding(horizontal = 4.dp, vertical = 8.dp),
                        ) {
                            QingTongWeekGrid(
                                week = data,
                                periodCount = periodCount,
                                dark = dark,
                                ink = ink,
                                muted = muted,
                                outline = outline,
                                onLessonClick = { lesson, day -> selected = lesson to day },
                            )
                            Spacer(Modifier.height(24.dp))
                        }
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
}

@Composable
private fun SegmentTab(
    label: String,
    selected: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val c = campusPalette()

    Box(
        modifier = modifier
            .clip(RoundedCornerShape(999.dp))
            .background(if (selected) c.primaryFill else Color.Transparent)
            .clickable(onClick = onClick)
            .padding(vertical = 7.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            label,
            color = if (selected) Color.White else c.muted,
            fontSize = 12.sp,
            fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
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
    onLessonClick: (Lesson, Int) -> Unit,
) {
    val c = campusPalette()

    val weekdayLabels = listOf("一", "二", "三", "四", "五", "六", "日")
    val dayCount = 7
    val timeCol = 64.dp
    val rowHeight = 86.dp
    val gutter = 5.dp
    val today = LocalDate.now()
    val todayIndex = (0 until dayCount).firstOrNull { week.dateAt(it) == today } ?: -1
    val monthLabel = "${week.monday.monthValue}月"
    val gridHeight = rowHeight * periodCount + gutter * (periodCount - 1).coerceAtLeast(0)

    Column(modifier = Modifier.fillMaxWidth()) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(
                modifier = Modifier.width(timeCol),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    monthLabel,
                    fontFamily = FontFamily.Monospace,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    color = muted,
                )
            }
            for (d in 0 until dayCount) {
                val date = week.dateAt(d)
                val isToday = d == todayIndex
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .padding(horizontal = 1.dp)
                        .clip(RoundedCornerShape(10.dp))
                        .background(if (isToday) c.primaryFill else Color.Transparent)
                        .padding(vertical = 8.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Text(
                        weekdayLabels[d],
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = if (isToday) Color.White else muted,
                    )
                    Text(
                        "%02d".format(date.dayOfMonth),
                        fontFamily = FontFamily.Monospace,
                        fontSize = 13.sp,
                        color = if (isToday) Color.White.copy(alpha = 0.92f) else muted,
                    )
                }
            }
        }

        Spacer(Modifier.height(8.dp))

        BoxWithConstraints(modifier = Modifier.fillMaxWidth()) {
            val dayWidth = (maxWidth - timeCol) / dayCount
            Row(modifier = Modifier.fillMaxWidth()) {
                Column(modifier = Modifier.width(timeCol)) {
                    for (p in 1..periodCount) {
                        val evening = PeriodAxis.isEvening(p)
                        val start = PeriodAxis.starts.getOrElse(p - 1) { "" }
                        val end = PeriodAxis.ends.getOrElse(p - 1) { "" }
                        Column(
                            modifier = Modifier
                                .height(rowHeight)
                                .fillMaxWidth()
                                .padding(bottom = if (p < periodCount) gutter else 0.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.Center,
                        ) {
                            Text(
                                "$p",
                                fontFamily = FontFamily.Monospace,
                                fontSize = 13.sp,
                                fontWeight = FontWeight.Bold,
                                color = if (evening) c.primary else ink,
                            )
                            Spacer(Modifier.height(2.dp))
                            Text(
                                start,
                                fontFamily = FontFamily.Monospace,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Medium,
                                color = muted,
                            )
                            Text(
                                end,
                                fontFamily = FontFamily.Monospace,
                                fontSize = 11.sp,
                                color = muted.copy(alpha = 0.85f),
                            )
                        }
                    }
                }

                for (d in 0 until dayCount) {
                    val isToday = d == todayIndex
                    Box(
                        modifier = Modifier
                            .width(dayWidth)
                            .height(gridHeight)
                            .padding(horizontal = 1.5.dp)
                            .then(
                                if (isToday) {
                                    Modifier
                                        .clip(RoundedCornerShape(10.dp))
                                        .background(
                                            if (dark) {
                                                c.surfaceVariant.copy(alpha = 0.18f)
                                            } else {
                                                c.surfaceVariant.copy(alpha = 0.35f)
                                            },
                                        )
                                } else {
                                    Modifier
                                },
                            ),
                    ) {
                        for (lesson in week.lessonsAt(d)) {
                            if (lesson.firstPeriod > periodCount) continue
                            val start = (lesson.firstPeriod - 1).coerceAtLeast(0)
                            val end = lesson.lastPeriod.coerceAtMost(periodCount)
                            val span = (end - start).coerceAtLeast(1)
                            val (bg, fg) = CoursePalette.tileOf(lesson.name, dark)
                            Column(
                                modifier = Modifier
                                    .padding(
                                        top = (rowHeight + gutter) * start,
                                        start = 1.dp,
                                        end = 1.dp,
                                    )
                                    .height(rowHeight * span + gutter * (span - 1))
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(10.dp))
                                    .background(bg)
                                    .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(10.dp))
                                    .clickable { onLessonClick(lesson, d) }
                                    .padding(horizontal = 5.dp, vertical = 6.dp),
                                verticalArrangement = Arrangement.SpaceBetween,
                            ) {
                                Text(
                                    lesson.name,
                                    color = fg,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    maxLines = if (span >= 2) 3 else 2,
                                    overflow = TextOverflow.Ellipsis,
                                    lineHeight = 15.sp,
                                )
                                Column {
                                    Text(
                                        "${lesson.startsAt}–${lesson.endsAt}",
                                        color = fg,
                                        fontSize = 10.sp,
                                        fontFamily = FontFamily.Monospace,
                                        fontWeight = FontWeight.Medium,
                                        maxLines = 1,
                                        overflow = TextOverflow.Clip,
                                    )
                                    Text(
                                        lesson.place,
                                        color = fg.copy(alpha = 0.9f),
                                        fontSize = 10.sp,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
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

