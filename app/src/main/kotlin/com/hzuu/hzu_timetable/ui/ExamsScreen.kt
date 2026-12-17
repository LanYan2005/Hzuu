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
import com.hzuu.hzu_timetable.data.api.ExamApi
import com.hzuu.hzu_timetable.data.model.ExamItem
import com.hzuu.hzu_timetable.data.model.ExamPage
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import kotlinx.coroutines.launch
import java.time.LocalDateTime

@Composable
fun ExamsScreen(
    repository: TimetableRepository,
    onBack: () -> Unit,
    onSignOut: () -> Unit,
) {
    var page by remember { mutableStateOf<ExamPage?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var previousYear by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val dark = isSystemInDarkTheme()
    val paper = if (dark) CampusColors.backgroundDark else CampusColors.backgroundLight
    val surfaceLowest = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLowest
    val ink = if (dark) CampusColors.inkDark else CampusColors.inkLight
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant
    val now = LocalDateTime.now()

    fun load(prev: Boolean) {
        scope.launch {
            loading = true
            error = null
            previousYear = prev
            runCatching { repository.fetchExams(previousYear = prev) }
                .onSuccess { page = it }
                .onFailure { error = it.message ?: "读取考试安排失败" }
            loading = false
        }
    }

    LaunchedEffect(repository) {
        load(prev = false)
    }

    val data = page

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
                        "考试时间",
                        fontSize = 22.sp,
                        fontWeight = FontWeight.Bold,
                        color = ink,
                    )
                    Text(
                        when {
                            loading -> "正在读取…"
                            data != null && data.fellBack -> "${data.termLabel} · 上学年"
                            data != null -> data.termLabel.ifBlank { "本学期" }
                            else -> "本学期考试"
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
                            if (previousYear) "上学年暂无考试安排" else "本学期暂未发布考试安排",
                            color = muted,
                            fontSize = 15.sp,
                        )
                        Spacer(Modifier.height(8.dp))
                        if (!previousYear) {
                            TextButton(onClick = { load(prev = true) }, enabled = !loading) {
                                Text("查看上学年安排", color = CampusColors.primary)
                            }
                        } else {
                            TextButton(onClick = { load(prev = false) }, enabled = !loading) {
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
                    val upcoming = data.upcoming(now)
                    val nextExam = upcoming.firstOrNull { it.startAt != null }
                        ?: upcoming.firstOrNull()
                    if (nextExam != null) {
                        val days = ExamApi.daysUntil(nextExam.startAt, now)
                        NextExamHero(item = nextExam, days = days)
                        Spacer(Modifier.height(14.dp))
                    }
                    if (data.batchName.isNotBlank()) {
                        Text(data.batchName, color = ink, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                        Spacer(Modifier.height(6.dp))
                    }
                    if (data.fellBack) {
                        Text(
                            "正在查看上学年考试安排（非本学期）。",
                            color = muted,
                            fontSize = 12.sp,
                        )
                        TextButton(onClick = { load(prev = false) }, enabled = !loading) {
                            Text("回到本学期", color = CampusColors.primary)
                        }
                        Spacer(Modifier.height(8.dp))
                    } else {
                        TextButton(onClick = { load(prev = true) }, enabled = !loading) {
                            Text("查看上学年安排", color = CampusColors.primary)
                        }
                    }
                    Text(
                        "共 ${data.items.size} 场 · 未考 ${upcoming.size} 场",
                        color = muted,
                        fontSize = 12.sp,
                    )
                    Spacer(Modifier.height(12.dp))
                    data.items.forEach { item ->
                        ExamCard(
                            item = item,
                            now = now,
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
private fun NextExamHero(item: ExamItem, days: Long?) {
    val chip = when {
        days == null -> "待定"
        days < 0L -> "已结束"
        days == 0L -> "今天"
        days == 1L -> "明天"
        else -> "${days} 天后"
    }
    val detail = buildString {
        if (item.rawTime.isNotBlank()) append(item.rawTime)
        if (item.place.isNotBlank()) {
            if (isNotEmpty()) append(" · ")
            append(item.place)
        }
    }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(CampusColors.primary)
            .padding(16.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                "最近一场考试",
                color = Color.White.copy(alpha = 0.92f),
                fontSize = 12.sp,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f),
            )
            Text(
                chip,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(Color.White.copy(alpha = 0.18f))
                    .padding(horizontal = 8.dp, vertical = 3.dp),
                color = Color.White,
                fontSize = 11.sp,
            )
        }
        Spacer(Modifier.height(8.dp))
        Text(
            item.courseName,
            color = Color.White,
            fontSize = 18.sp,
            fontWeight = FontWeight.Bold,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
        )
        if (detail.isNotBlank()) {
            Spacer(Modifier.height(6.dp))
            Text(
                detail,
                color = Color.White.copy(alpha = 0.88f),
                fontSize = 13.sp,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@Composable
private fun ExamCard(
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
        else -> Triple("${days}天后", CampusColors.badgeBg, CampusColors.badgeFg)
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
            Text(
                item.courseName,
                color = ink,
                fontWeight = FontWeight.SemiBold,
                fontSize = 15.sp,
                modifier = Modifier.weight(1f),
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
            Spacer(Modifier.width(8.dp))
            Text(
                chip,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(chipBg)
                    .padding(horizontal = 8.dp, vertical = 3.dp),
                color = chipFg,
                fontSize = 11.sp,
            )
        }
        Spacer(Modifier.height(8.dp))
        Text(
            item.rawTime.ifBlank { "时间待定" },
            color = ink,
            fontSize = 13.sp,
            fontWeight = FontWeight.Medium,
        )
        Spacer(Modifier.height(4.dp))
        Text(
            listOf(item.campus, item.place, item.examMethod)
                .filter { it.isNotBlank() }
                .joinToString(" · ")
                .ifBlank { "考场待定" },
            color = muted,
            fontSize = 12.sp,
        )
    }
}
