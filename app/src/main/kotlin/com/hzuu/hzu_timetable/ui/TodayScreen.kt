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
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.filled.NotificationsActive
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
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
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.data.model.Lesson
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import com.hzuu.hzu_timetable.ui.theme.CoursePalette
import java.time.LocalDate

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TodayScreen(
    repository: TimetableRepository,
    onSignOut: () -> Unit,
    embedded: Boolean = false,
) {
    var week by remember { mutableStateOf<TimetableWeek?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var selected by remember { mutableStateOf<Lesson?>(null) }
    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant
    val weekdayLabels = listOf("周一", "周二", "周三", "周四", "周五", "周六", "周日")
    val now = LocalDate.now()

    LaunchedEffect(repository) {
        loading = true
        error = null
        runCatching { repository.fetchWeek(repository.referenceWeek) }
            .onSuccess { week = it }
            .onFailure { error = it.message ?: "读取今日课表失败" }
        loading = false
    }

    val nowMin = rememberNowMinutes()
    val lessons = remember(week) { todayLessonsOf(week) }
    val ongoing = remember(lessons, nowMin) { currentLesson(lessons, nowMin) }
    val next = remember(lessons, nowMin) { nextUpcomingLesson(lessons, nowMin) }
    val focus = ongoing ?: next
    val statusTitle = remember(lessons, nowMin) { todayStatusTitle(lessons, nowMin) }
    val summary = remember(lessons, nowMin) { todaySummaryLine(lessons, nowMin) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(if (embedded) Color.Transparent else paper),
    ) {
        if (!embedded) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(surfaceLowest)
                    .border(1.dp, outline.copy(alpha = 0.55f))
                    .padding(horizontal = 16.dp, vertical = 12.dp),
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            "今日日程",
                            fontSize = 24.sp,
                            fontWeight = FontWeight.Bold,
                            color = ink,
                        )
                        Spacer(Modifier.height(4.dp))
                        Text(
                            "${weekdayLabels[now.dayOfWeek.value - 1]} · ${now.monthValue}月${now.dayOfMonth}日",
                            color = muted,
                            fontSize = 13.sp,
                        )
                    }
                    TextButton(onClick = onSignOut) {
                        Text("退出", color = c.danger, fontSize = 13.sp)
                    }
                }
                Spacer(Modifier.height(10.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = when {
                            loading -> "读取中…"
                            lessons.isEmpty() -> "今日无课"
                            else -> "共 ${lessons.size} 节课"
                        },
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(c.badgeBg)
                            .padding(horizontal = 10.dp, vertical = 4.dp),
                        color = c.badgeFg,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Medium,
                    )
                    Spacer(Modifier.width(8.dp))
                    Text(statusTitle, color = muted, fontSize = 12.sp)
                }
            }
        }

        when {
            loading && week == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        CircularProgressIndicator(color = c.primary)
                        Spacer(Modifier.height(12.dp))
                        Text("正在读取今日课表…", color = muted, fontSize = 13.sp)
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
                    val bannerBody: String
                    when {
                        lessons.isEmpty() -> {
                            bannerBg = c.surfaceContainer
                            bannerFg = ink
                            bannerTitle = "今日无课"
                            bannerBody = "今天没有课程安排，休息一下也好。"
                        }
                        ongoing != null -> {
                            bannerBg = c.tileAmber
                            bannerFg = c.onTileAmber
                            bannerTitle = "正在上课 · ${ongoing.startsAt}–${ongoing.endsAt}"
                            bannerBody = "${ongoing.name} · ${ongoing.place}"
                        }
                        next != null -> {
                            bannerBg = c.tileAmber
                            bannerFg = c.onTileAmber
                            bannerTitle = "下一节 · ${next.startsAt}–${next.endsAt}"
                            bannerBody = "${next.name} · ${next.place}"
                        }
                        else -> {
                            bannerBg = c.tileSage
                            bannerFg = c.onTileSage
                            bannerTitle = "今日课已上完"
                            bannerBody = "今天的 ${lessons.size} 节课都结束了。"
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
                                fontWeight = FontWeight.SemiBold,
                                fontSize = 13.sp,
                                modifier = Modifier.weight(1f),
                            )
                            if (focus != null) {
                                Text(
                                    focus.periods,
                                    fontFamily = FontFamily.Monospace,
                                    color = bannerFg,
                                    fontSize = 11.sp,
                                )
                            }
                        }
                        Spacer(Modifier.height(8.dp))
                        if (focus != null) {
                            Text(
                                focus.name,
                                color = bannerFg,
                                fontSize = 18.sp,
                                fontWeight = FontWeight.Bold,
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
                                Text(focus.place, color = bannerFg, fontSize = 13.sp)
                                Spacer(Modifier.width(12.dp))
                                Icon(
                                    Icons.Filled.Person,
                                    null,
                                    tint = bannerFg,
                                    modifier = Modifier.size(16.dp),
                                )
                                Spacer(Modifier.width(4.dp))
                                Text(focus.teacher, color = bannerFg, fontSize = 13.sp)
                            }
                        } else {
                            Text(bannerBody, color = bannerFg.copy(alpha = 0.9f), fontSize = 14.sp)
                            Spacer(Modifier.height(4.dp))
                            Text(summary, color = bannerFg.copy(alpha = 0.75f), fontSize = 12.sp)
                        }
                    }

                    Spacer(Modifier.height(16.dp))
                    Text("今日课程", fontWeight = FontWeight.SemiBold, color = ink, fontSize = 15.sp)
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
                                "今天没有课程安排",
                                color = muted,
                                fontSize = 15.sp,
                                fontWeight = FontWeight.Medium,
                            )
                            Spacer(Modifier.height(6.dp))
                            Text(
                                "去「周课表」看看本周其它安排吧",
                                color = muted.copy(alpha = 0.8f),
                                fontSize = 12.sp,
                            )
                        }
                    } else {
                        lessons.forEach { lesson ->
                            val status = lessonStatus(lesson, nowMin)
                            val (bg, fg) = CoursePalette.tileOf(lesson.name, dark)
                            val chip = statusLabel(status)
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
                                        fontWeight = FontWeight.SemiBold,
                                        fontSize = 15.sp,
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
                                        fontSize = 11.sp,
                                    )
                                }
                                Spacer(Modifier.height(8.dp))
                                Text(
                                    "${lesson.startsAt}–${lesson.endsAt} · ${lesson.periods}",
                                    color = fg,
                                    fontSize = 12.sp,
                                    fontFamily = FontFamily.Monospace,
                                )
                                Spacer(Modifier.height(4.dp))
                                Text(
                                    "${lesson.place} · ${lesson.teacher}",
                                    color = fg.copy(alpha = 0.85f),
                                    fontSize = 12.sp,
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
                Text(lesson.name, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = ink)
                Spacer(Modifier.height(6.dp))
                Text(lesson.periods, color = muted, fontSize = 13.sp)
                Spacer(Modifier.height(16.dp))
                Text("上课时间  ${lesson.startsAt}–${lesson.endsAt}", color = ink, fontSize = 14.sp)
                Text("上课地点  ${lesson.place}", color = ink, fontSize = 14.sp)
                Text("任课教师  ${lesson.teacher}", color = ink, fontSize = 14.sp)
                Spacer(Modifier.height(12.dp))
                TextButton(onClick = { selected = null }, modifier = Modifier.align(Alignment.End)) {
                    Text("知道了", color = c.primary, fontWeight = FontWeight.SemiBold)
                }
                Spacer(Modifier.height(16.dp))
            }
        }
    }
}
