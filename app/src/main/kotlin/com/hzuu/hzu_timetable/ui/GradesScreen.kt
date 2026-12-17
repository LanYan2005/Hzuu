package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.data.model.GradeItem
import com.hzuu.hzu_timetable.data.model.GradePage
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

@Composable
fun GradesScreen(
    repository: TimetableRepository,
    onBack: () -> Unit,
    onSignOut: () -> Unit,
) {
    var page by remember { mutableStateOf<GradePage?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var viewingPrevious by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val dark = isSystemInDarkTheme()
    val paper = if (dark) CampusColors.backgroundDark else CampusColors.backgroundLight
    val surfaceLowest = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLowest
    val ink = if (dark) CampusColors.inkDark else CampusColors.inkLight
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant

    fun load(previousYear: Boolean) {
        scope.launch {
            loading = true
            error = null
            viewingPrevious = previousYear
            runCatching { repository.fetchGrades(previousYear = previousYear) }
                .onSuccess { page = it }
                .onFailure {
                    error = it.message ?: "读取成绩失败"
                    page = null
                }
            loading = false
        }
    }

    LaunchedEffect(repository) {
        load(previousYear = false)
    }

    val data = page
    val avg = data?.averageScore

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(paper)
            .navigationBarsPadding(),
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(surfaceLowest)
                .border(1.dp, outline.copy(alpha = 0.55f))
                .padding(horizontal = 8.dp, vertical = 8.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack, modifier = Modifier.size(36.dp)) {
                    Icon(
                        Icons.AutoMirrored.Filled.ArrowBack,
                        contentDescription = "返回",
                        tint = muted,
                    )
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        "考试成绩",
                        fontSize = 22.sp,
                        fontWeight = FontWeight.Bold,
                        color = ink,
                    )
                    Text(
                        when {
                            loading -> "正在读取…"
                            data != null && data.items.isNotEmpty() -> {
                                if (viewingPrevious) "上学年 · ${data.termLabel}" else data.termLabel
                            }
                            viewingPrevious -> "上学年 · 暂无成绩"
                            else -> "本学期成绩"
                        },
                        color = muted,
                        fontSize = 12.sp,
                    )
                }
                TextButton(onClick = onSignOut) {
                    Text("退出", color = CampusColors.danger, fontSize = 13.sp)
                }
            }
        }

        when {
            loading && data == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator(color = CampusColors.primary)
                }
            }
            error != null && data == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(error ?: "加载失败", color = muted)
                        Spacer(Modifier.height(8.dp))
                        TextButton(onClick = onSignOut) {
                            Text("重新登录", color = CampusColors.primary)
                        }
                    }
                }
            }
            data == null || data.items.isEmpty() -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            if (viewingPrevious) "上学年暂无成绩记录" else "本学期暂未出分",
                            color = muted,
                            fontSize = 15.sp,
                        )
                        Spacer(Modifier.height(8.dp))
                        if (!viewingPrevious) {
                            TextButton(
                                onClick = { load(previousYear = true) },
                                enabled = !loading,
                            ) {
                                Text("查看上学年成绩", color = CampusColors.primary)
                            }
                        } else {
                            TextButton(
                                onClick = { load(previousYear = false) },
                                enabled = !loading,
                            ) {
                                Text("回到本学期", color = CampusColors.primary)
                            }
                        }
                    }
                }
            }
            else -> {
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .verticalScroll(rememberScrollState())
                        .padding(16.dp),
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .background(CampusColors.primary)
                            .padding(16.dp),
                    ) {
                        SummaryCell(
                            label = "平均绩点",
                            value = data.averageGpa?.let { String.format("%.2f", it) } ?: "—",
                            modifier = Modifier.weight(1f),
                        )
                        SummaryCell(
                            label = "加权均分",
                            value = avg?.let { String.format("%.1f", it) } ?: "—",
                            modifier = Modifier.weight(1f),
                        )
                        SummaryCell(
                            label = "已获学分",
                            value = data.totalCredits?.let {
                                if (it == it.toLong().toDouble()) "${it.toLong()}"
                                else String.format("%.1f", it)
                            } ?: "${data.scored.size}",
                            modifier = Modifier.weight(1f),
                        )
                    }
                    if (viewingPrevious || data.fellBack) {
                        Spacer(Modifier.height(10.dp))
                        Text(
                            "正在查看上学年成绩（非本学期）。",
                            color = muted,
                            fontSize = 12.sp,
                        )
                        TextButton(
                            onClick = { load(previousYear = false) },
                            enabled = !loading,
                        ) {
                            Text("回到本学期", color = CampusColors.primary)
                        }
                    } else {
                        Spacer(Modifier.height(4.dp))
                        TextButton(
                            onClick = { load(previousYear = true) },
                            enabled = !loading,
                        ) {
                            Text("查看上学年成绩", color = CampusColors.primary)
                        }
                    }
                    Spacer(Modifier.height(10.dp))
                    data.items.forEach { item ->
                        GradeCard(
                            item = item,
                            surface = surfaceLowest,
                            outline = outline,
                            ink = ink,
                            muted = muted,
                        )
                        Spacer(Modifier.height(10.dp))
                    }
                    Spacer(Modifier.height(16.dp))
                }
            }
        }
    }
}

@Composable
private fun SummaryCell(label: String, value: String, modifier: Modifier = Modifier) {
    Column(modifier = modifier, horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(2.dp))
        Text(label, color = Color.White.copy(alpha = 0.85f), fontSize = 12.sp)
    }
}

@Composable
private fun GradeCard(
    item: GradeItem,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
) {
    val scoreColor = when {
        item.voided -> muted
        (item.scoreValue ?: 0.0) >= 90 -> CampusColors.primary
        (item.scoreValue ?: 0.0) >= 60 -> ink
        else -> CampusColors.danger
    }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(surface)
            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
            .padding(14.dp),
    ) {
        Row(verticalAlignment = Alignment.Top) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    item.courseName,
                    color = ink,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 15.sp,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    listOf(item.courseNature, item.examType, item.credit?.let { "${it}学分" })
                        .filter { !it.isNullOrBlank() }
                        .joinToString(" · ")
                        .ifBlank { item.courseCode.ifBlank { "成绩记录" } },
                    color = muted,
                    fontSize = 12.sp,
                )
            }
            Spacer(Modifier.width(10.dp))
            Column(horizontalAlignment = Alignment.End) {
                Text(
                    item.scoreText,
                    color = scoreColor,
                    fontSize = 22.sp,
                    fontWeight = FontWeight.Bold,
                )
                item.gpa?.let {
                    Text(
                        "绩点 ${formatGpa(it)}",
                        color = muted,
                        fontSize = 11.sp,
                    )
                }
            }
        }
        if (item.voided) {
            Spacer(Modifier.height(6.dp))
            Text("该成绩已作废", color = CampusColors.danger, fontSize = 12.sp)
        }
    }
}

private fun formatGpa(value: Double): String {
    val rounded = (value * 100).roundToInt() / 100.0
    return if (rounded == rounded.toInt().toDouble()) {
        rounded.toInt().toString()
    } else {
        String.format("%.2f", rounded)
    }
}
