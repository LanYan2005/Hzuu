package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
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
import androidx.compose.material.icons.filled.Add
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.data.model.TimetableWeek
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import com.hzuu.hzu_timetable.ui.theme.CoursePalette

private enum class CourseFilter { All, Practice, Theory }

@Composable
fun CoursesScreen(
    repository: TimetableRepository,
    onSignOut: () -> Unit,
    embedded: Boolean = false,
) {
    var week by remember { mutableStateOf<TimetableWeek?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var filter by remember { mutableStateOf(CourseFilter.All) }
    var showAdd by remember { mutableStateOf(false) }
    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant

    LaunchedEffect(repository) {
        loading = true
        error = null
        runCatching { repository.fetchWeek(repository.referenceWeek) }
            .onSuccess { week = it }
            .onFailure { error = it.message ?: "读取课程失败" }
        loading = false
    }

    val allCourses = remember(week) { aggregateCourses(week) }
    val courses = remember(allCourses, filter) {
        when (filter) {
            CourseFilter.All -> allCourses
            CourseFilter.Practice -> allCourses.filter { it.practice }
            CourseFilter.Theory -> allCourses.filter { !it.practice }
        }
    }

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
                            "${repository.termLabel} · 贺州学院",
                            color = muted,
                            fontSize = 12.sp,
                        )
                        Spacer(Modifier.height(4.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(
                                "全部课程",
                                fontSize = 22.sp,
                                fontWeight = FontWeight.Bold,
                                color = ink,
                            )
                            if (allCourses.isNotEmpty()) {
                                Spacer(Modifier.width(8.dp))
                                Text(
                                    "${allCourses.size} 门",
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(999.dp))
                                        .background(c.tileEmerald)
                                        .padding(horizontal = 8.dp, vertical = 3.dp),
                                    color = c.onTileEmerald,
                                    fontSize = 12.sp,
                                )
                            }
                        }
                    }
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(c.primaryFill)
                            .clickable { showAdd = true }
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
        }
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp)
                .padding(
                    top = if (embedded) 8.dp else 0.dp,
                    bottom = 8.dp,
                ),
        ) {
            FilterChip("全部", filter == CourseFilter.All, outline, ink) {
                filter = CourseFilter.All
            }
            Spacer(Modifier.width(8.dp))
            FilterChip("理论", filter == CourseFilter.Theory, outline, ink) {
                filter = CourseFilter.Theory
            }
            Spacer(Modifier.width(8.dp))
            FilterChip("实践", filter == CourseFilter.Practice, outline, ink) {
                filter = CourseFilter.Practice
            }
        }

        when {
            loading && week == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator(color = c.primary)
                }
            }
            error != null && week == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text(error ?: "加载失败", color = muted)
                }
            }
            courses.isEmpty() -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text(
                        if (allCourses.isEmpty()) "本周暂无课程" else "该分类下没有课程",
                        color = muted,
                    )
                }
            }
            else -> {
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .verticalScroll(rememberScrollState())
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                ) {
                    courses.forEach { course ->
                        val (bg, fg) = CoursePalette.tileOf(course.name, dark)
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(bottom = 10.dp)
                                .clip(RoundedCornerShape(12.dp))
                                .background(surfaceLowest)
                                .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
                                .padding(16.dp),
                        ) {
                            Row(verticalAlignment = Alignment.Top) {
                                Box(
                                    modifier = Modifier
                                        .padding(top = 4.dp)
                                        .size(12.dp)
                                        .clip(CircleShape)
                                        .background(bg)
                                        .border(1.dp, outline.copy(alpha = 0.5f), CircleShape),
                                )
                                Spacer(Modifier.width(10.dp))
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        course.name,
                                        color = ink,
                                        fontWeight = FontWeight.SemiBold,
                                        fontSize = 15.sp,
                                    )
                                    Spacer(Modifier.height(4.dp))
                                    Text(
                                        "${if (course.practice) "实践课" else "理论课"} · ${course.teacher}",
                                        color = muted,
                                        fontSize = 12.sp,
                                    )
                                }
                                Text(
                                    if (course.practice) "实践" else "理论",
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(999.dp))
                                        .background(bg)
                                        .padding(horizontal = 8.dp, vertical = 3.dp),
                                    color = fg,
                                    fontSize = 11.sp,
                                )
                            }
                            Spacer(Modifier.height(10.dp))
                            Text(
                                course.places.joinToString(" · ").ifBlank { "地点待定" },
                                color = muted,
                                fontSize = 12.sp,
                            )
                            Spacer(Modifier.height(4.dp))
                            Text(course.periodsLabel, color = muted, fontSize = 12.sp)
                        }
                    }
                    Spacer(Modifier.height(24.dp))
                }
            }
        }
    }

    if (showAdd) {
        AddCourseDialog(
            onDismiss = { showAdd = false },
            onConfirm = { showAdd = false },
        )
    }
}

@Composable
private fun FilterChip(
    label: String,
    selected: Boolean,
    outline: Color,
    ink: Color,
    onClick: () -> Unit,
) {
    val c = campusPalette()

    Text(
        text = label,
        modifier = Modifier
            .clip(RoundedCornerShape(999.dp))
            .clickable(onClick = onClick)
            .background(
                if (selected) c.primaryFill else Color.Transparent,
            )
            .border(
                1.dp,
                if (selected) c.primaryFill else outline.copy(alpha = 0.6f),
                RoundedCornerShape(999.dp),
            )
            .padding(horizontal = 12.dp, vertical = 6.dp),
        color = if (selected) Color.White else ink,
        fontSize = 12.sp,
        fontWeight = FontWeight.Medium,
    )
}
