package com.hzuu.hzu_timetable.ui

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
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.filled.NotificationsActive
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.hzuu.hzu_timetable.data.model.Lesson
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.ui.theme.CampusMonoFont
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import com.hzuu.hzu_timetable.ui.theme.CoursePalette
import java.time.LocalDate

/** Stitch `_3` / `_11` 今日日程 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
@Suppress("UNUSED_PARAMETER")
fun TodayScreen(
    repository: TimetableRepository,
    onSignOut: () -> Unit,
    embedded: Boolean = false,
) {
    var week by remember { mutableStateOf<TimetableWeek?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var selected by remember { mutableStateOf<Lesson?>(null) }
    val today = LocalDate.now()
    var selectedDay by remember {
        mutableIntStateOf((today.dayOfWeek.value - 1).coerceIn(0, 6))
    }
    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val surfaceLow = c.surfaceLow
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant
    val dayShort = listOf("一", "二", "三", "四", "五", "六", "日")
    val weekdayLabels = listOf("周一", "周二", "周三", "周四", "周五", "周六", "周日")

    LaunchedEffect(repository) {
        loading = true
        error = null
        runCatching { repository.fetchWeek(repository.referenceWeek) }
            .onSuccess { data ->
                week = data
                val idx = (0 until 7).firstOrNull { data.dateAt(it) == today }
                if (idx != null) selectedDay = idx
            }
            .onFailure { error = it.message ?: "读取今日课表失败" }
        loading = false
    }

    val nowMin = rememberNowMinutes()
    val selectedDate = remember(week, selectedDay) {
        week?.dateAt(selectedDay) ?: today.plusDays((selectedDay - (today.dayOfWeek.value - 1)).toLong())
    }
    val isToday = selectedDate == today
    val lessons = remember(week, selectedDay) {
        week?.lessonsAt(selectedDay).orEmpty()
    }
    val ongoing = remember(lessons, nowMin, isToday) {
        if (isToday) currentLesson(lessons, nowMin) else null
    }
    val next = remember(lessons, nowMin, isToday) {
        if (isToday) nextUpcomingLesson(lessons, nowMin) else lessons.firstOrNull()
    }
    val focus = ongoing ?: next
    val heading = if (isToday) "今日日程" else "${weekdayLabels[selectedDay]}日程"
    val dateBadge = "${selectedDate.monthValue}月${selectedDate.dayOfMonth}日 ${weekdayLabels[selectedDay]}"

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(if (embedded) Color.Transparent else paper),
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(if (embedded) Color.Transparent else surfaceLowest)
                .then(
                    if (embedded) Modifier else Modifier.border(1.dp, outline.copy(alpha = 0.55f)),
                )
                .padding(horizontal = 16.dp, vertical = if (embedded) 8.dp else 12.dp),
        ) {
            if (!embedded) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            "${repository.termLabel} · 第 ${repository.referenceWeek} 周",
                            color = muted,
                            style = MaterialTheme.typography.labelMedium,
                        )
                        Spacer(Modifier.height(4.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(
                                heading,
                                color = ink,
                                style = MaterialTheme.typography.headlineLarge,
                            )
                            Spacer(Modifier.width(8.dp))
                            Text(
                                dateBadge,
                                modifier = Modifier
                                    .clip(RoundedCornerShape(999.dp))
                                    .background(c.tileEmerald)
                                    .padding(horizontal = 8.dp, vertical = 3.dp),
                                color = c.onTileEmerald,
                                style = MaterialTheme.typography.labelSmall,
                            )
                        }
                    }
                    Text(
                        text = when {
                            loading -> "读取中…"
                            lessons.isEmpty() -> "无课"
                            else -> "共 ${lessons.size} 节"
                        },
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(surfaceLow)
                            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(999.dp))
                            .padding(horizontal = 10.dp, vertical = 4.dp),
                        color = muted,
                        style = MaterialTheme.typography.labelSmall,
                    )
                }
                Spacer(Modifier.height(12.dp))
            } else {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        heading,
                        color = ink,
                        style = MaterialTheme.typography.titleMedium,
                        modifier = Modifier.weight(1f),
                    )
                    Text(
                        text = if (lessons.isEmpty()) "无课" else "共 ${lessons.size} 节",
                        color = muted,
                        style = MaterialTheme.typography.labelSmall,
                    )
                }
                Spacer(Modifier.height(10.dp))
            }

            // Stitch 7-day selector strip
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                for (day in 0 until 7) {
                    val date = week?.dateAt(day) ?: today.plusDays((day - (today.dayOfWeek.value - 1)).toLong())
                    val selectedPill = day == selectedDay
                    Column(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(8.dp))
                            .background(if (selectedPill) c.primaryFill else surfaceLow)
                            .clickable { selectedDay = day }
                            .padding(vertical = 8.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        Text(
                            dayShort[day],
                            color = if (selectedPill) Color.White else muted,
                            style = MaterialTheme.typography.labelSmall,
                            fontWeight = FontWeight.SemiBold,
                        )
                        Spacer(Modifier.height(2.dp))
                        Text(
                            "%02d".format(date.dayOfMonth),
                            color = if (selectedPill) Color.White else ink,
                            style = MaterialTheme.typography.labelSmall.copy(
                                fontFamily = CampusMonoFont,
                            ),
                        )
                    }
                }
            }
        }

        when {
            loading && week == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        CircularProgressIndicator(color = c.primary)
                        Spacer(Modifier.height(12.dp))
                        Text("正在读取课表…", color = muted, style = MaterialTheme.typography.bodySmall)
                    }
                }
            }
            error != null && week == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text(error ?: "加载失败", color = muted)
                }
            }
            else -> {
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .verticalScroll(rememberScrollState())
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                ) {
                    val bannerBg: Color
                    val bannerFg: Color
                    val bannerTitle: String
                    when {
                        lessons.isEmpty() -> {
                            bannerBg = c.surfaceContainer
                            bannerFg = ink
                            bannerTitle = if (isToday) "今日无课" else "当天无课"
                        }
                        ongoing != null -> {
                            bannerBg = c.tileAmber
                            bannerFg = c.onTileAmber
                            bannerTitle = "正在上课 · ${ongoing.startsAt} 开始"
                        }
                        isToday && next != null -> {
                            bannerBg = c.tileAmber
                            bannerFg = c.onTileAmber
                            bannerTitle = "下一节课 · ${next.startsAt} 开始"
                        }
                        !isToday && next != null -> {
                            bannerBg = c.tileSage
                            bannerFg = c.onTileSage
                            bannerTitle = "首节 · ${next.startsAt}–${next.endsAt}"
                        }
                        else -> {
                            bannerBg = c.tileSage
                            bannerFg = c.onTileSage
                            bannerTitle = if (isToday) "今日课已上完" else "当天课程"
                        }
                    }
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .background(bannerBg)
                            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
                            .padding(16.dp),
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            if (focus != null) {
                                Icon(
                                    Icons.Filled.NotificationsActive,
                                    contentDescription = null,
                                    tint = bannerFg,
                                    modifier = Modifier.size(18.dp),
                                )
                                Spacer(Modifier.width(6.dp))
                            }
                            Text(
                                bannerTitle,
                                color = bannerFg,
                                style = MaterialTheme.typography.labelLarge,
                                modifier = Modifier.weight(1f),
                            )
                            if (focus != null) {
                                Text(
                                    focus.periods,
                                    color = bannerFg,
                                    style = MaterialTheme.typography.labelSmall.copy(
                                        fontFamily = CampusMonoFont,
                                    ),
                                )
                            }
                        }
                        Spacer(Modifier.height(8.dp))
                        if (focus != null) {
                            Text(
                                focus.name,
                                color = bannerFg,
                                style = MaterialTheme.typography.headlineMedium,
                            )
                            Spacer(Modifier.height(6.dp))
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Icon(
                                    Icons.Filled.LocationOn,
                                    null,
                                    tint = bannerFg,
                                    modifier = Modifier.size(16.dp),
                                )
                                Spacer(Modifier.width(4.dp))
                                Text(
                                    focus.place,
                                    color = bannerFg,
                                    style = MaterialTheme.typography.bodySmall,
                                )
                                Spacer(Modifier.width(12.dp))
                                Icon(
                                    Icons.Filled.Person,
                                    null,
                                    tint = bannerFg,
                                    modifier = Modifier.size(16.dp),
                                )
                                Spacer(Modifier.width(4.dp))
                                Text(
                                    focus.teacher,
                                    color = bannerFg,
                                    style = MaterialTheme.typography.bodySmall,
                                )
                            }
                        } else {
                            Text(
                                if (isToday) "今天没有课程安排，休息一下也好。" else "这一天没有课程安排。",
                                color = bannerFg.copy(alpha = 0.9f),
                                style = MaterialTheme.typography.bodyMedium,
                            )
                        }
                    }

                    Spacer(Modifier.height(16.dp))
                    Text(
                        if (isToday) "今日课程" else "${weekdayLabels[selectedDay]}课程",
                        style = MaterialTheme.typography.titleMedium,
                        color = ink,
                    )
                    Spacer(Modifier.height(8.dp))

                    if (lessons.isEmpty()) {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(12.dp))
                                .background(surfaceLowest)
                                .border(1.dp, outline.copy(alpha = 0.5f), RoundedCornerShape(12.dp))
                                .padding(24.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                        ) {
                            Text(
                                "当天没有课程安排",
                                color = muted,
                                style = MaterialTheme.typography.titleMedium,
                            )
                            Spacer(Modifier.height(6.dp))
                            Text(
                                "切换上方日期，或去「周课表」查看本周安排",
                                color = muted.copy(alpha = 0.8f),
                                style = MaterialTheme.typography.bodySmall,
                            )
                        }
                    } else {
                        lessons.forEach { lesson ->
                            val status = if (isToday) {
                                lessonStatus(lesson, nowMin)
                            } else {
                                LessonStatus.Upcoming
                            }
                            val (bg, fg) = CoursePalette.tileOf(lesson.name, dark)
                            val chip = if (isToday) {
                                statusLabel(status)
                            } else {
                                periodOfDayLabel(lesson.startsAt)
                            }
                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(bottom = 10.dp)
                                    .clip(RoundedCornerShape(12.dp))
                                    .background(bg)
                                    .border(
                                        1.dp,
                                        outline.copy(alpha = 0.55f),
                                        RoundedCornerShape(12.dp),
                                    )
                                    .clickable { selected = lesson }
                                    .padding(14.dp),
                            ) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Text(
                                        lesson.name,
                                        color = fg,
                                        style = MaterialTheme.typography.titleMedium,
                                        modifier = Modifier.weight(1f),
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                    )
                                    Text(
                                        chip,
                                        modifier = Modifier
                                            .clip(RoundedCornerShape(999.dp))
                                            .background(surfaceLowest.copy(alpha = 0.85f))
                                            .padding(horizontal = 8.dp, vertical = 3.dp),
                                        color = ink,
                                        style = MaterialTheme.typography.labelSmall,
                                    )
                                }
                                Spacer(Modifier.height(8.dp))
                                Text(
                                    "${lesson.startsAt}–${lesson.endsAt} · ${lesson.periods}",
                                    color = fg,
                                    style = MaterialTheme.typography.bodySmall.copy(
                                        fontFamily = CampusMonoFont,
                                    ),
                                )
                                Spacer(Modifier.height(4.dp))
                                Text(
                                    "${lesson.place} · ${lesson.teacher}",
                                    color = fg.copy(alpha = 0.85f),
                                    style = MaterialTheme.typography.bodySmall,
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(24.dp))
                }
            }
        }
    }

    selected?.let { lesson ->
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { selected = null },
            sheetState = sheetState,
            containerColor = surfaceLowest,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        ) {
            Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 8.dp)) {
                Text(lesson.name, style = MaterialTheme.typography.headlineMedium, color = ink)
                Spacer(Modifier.height(6.dp))
                Text(lesson.periods, color = muted, style = MaterialTheme.typography.bodySmall)
                Spacer(Modifier.height(16.dp))
                Text(
                    "上课时间  ${lesson.startsAt}–${lesson.endsAt}",
                    color = ink,
                    style = MaterialTheme.typography.bodyMedium,
                )
                Text(
                    "上课地点  ${lesson.place}",
                    color = ink,
                    style = MaterialTheme.typography.bodyMedium,
                )
                Text(
                    "任课教师  ${lesson.teacher}",
                    color = ink,
                    style = MaterialTheme.typography.bodyMedium,
                )
                Spacer(Modifier.height(12.dp))
                TextButton(onClick = { selected = null }, modifier = Modifier.align(Alignment.End)) {
                    Text("知道了", color = c.primary, fontWeight = FontWeight.SemiBold)
                }
                Spacer(Modifier.height(16.dp))
            }
        }
    }
}

private fun periodOfDayLabel(startsAt: String): String {
    val minutes = minutesOf(startsAt) ?: return "待定"
    return when {
        minutes < 12 * 60 -> "上午"
        minutes < 18 * 60 -> "下午"
        else -> "晚间"
    }
}
