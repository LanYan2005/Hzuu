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
import androidx.compose.material3.MaterialTheme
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
import com.hzuu.hzu_timetable.data.api.ExamApi
import com.hzuu.hzu_timetable.data.model.ExamItem
import com.hzuu.hzu_timetable.data.model.ExamPage
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import kotlinx.coroutines.launch
import java.time.LocalDateTime

private enum class ExamFilter { All, Upcoming, Done }

/** Stitch `_6` / `_13` 考试时间 */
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
    var filter by remember { mutableStateOf(ExamFilter.All) }
    val scope = rememberCoroutineScope()
    val c = campusPalette()
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant
    val now = LocalDateTime.now()

    fun load(prev: Boolean) {
        scope.launch {
            loading = true
            error = null
            previousYear = prev
            filter = ExamFilter.All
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
    val upcoming = remember(data, now) { data?.upcoming(now).orEmpty() }
    val filtered = remember(data, filter, upcoming) {
        when (filter) {
            ExamFilter.All -> data?.items.orEmpty()
            ExamFilter.Upcoming -> upcoming
            ExamFilter.Done -> {
                val upcomingKeys = upcoming.map { it.courseName to it.rawTime }.toSet()
                data?.items?.filter { (it.courseName to it.rawTime) !in upcomingKeys }.orEmpty()
            }
        }
    }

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
                        when {
                            loading -> "正在读取…"
                            data != null && data.fellBack -> "${data.termLabel} · 上学年"
                            data != null -> data.termLabel.ifBlank { "本学期" }
                            else -> "本学期考试"
                        },
                        color = muted,
                        style = MaterialTheme.typography.labelMedium,
                    )
                    Text(
                        "考试时间",
                        style = MaterialTheme.typography.headlineLarge,
                        color = ink,
                    )
                }
                TextButton(onClick = onSignOut) {
                    Text("退出", color = c.danger, style = MaterialTheme.typography.labelLarge)
                }
            }
            if (data != null && data.items.isNotEmpty()) {
                Spacer(Modifier.height(8.dp))
                Row(
                    modifier = Modifier.padding(horizontal = 8.dp),
                ) {
                    ExamFilterChip(
                        label = "全部 (${data.items.size})",
                        selected = filter == ExamFilter.All,
                        onClick = { filter = ExamFilter.All },
                    )
                    Spacer(Modifier.width(8.dp))
                    ExamFilterChip(
                        label = "未考 (${upcoming.size})",
                        selected = filter == ExamFilter.Upcoming,
                        onClick = { filter = ExamFilter.Upcoming },
                    )
                    Spacer(Modifier.width(8.dp))
                    ExamFilterChip(
                        label = "已考 (${data.items.size - upcoming.size})",
                        selected = filter == ExamFilter.Done,
                        onClick = { filter = ExamFilter.Done },
                    )
                }
                Spacer(Modifier.height(4.dp))
            }
        }

        when {
            loading && data == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator(color = c.primary)
                }
            }
            error != null && data == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(error ?: "加载失败", color = muted)
                        Spacer(Modifier.height(8.dp))
                        TextButton(onClick = onSignOut) {
                            Text("重新登录", color = c.primary)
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
                            style = MaterialTheme.typography.titleMedium,
                        )
                        Spacer(Modifier.height(8.dp))
                        if (!previousYear) {
                            TextButton(onClick = { load(prev = true) }, enabled = !loading) {
                                Text("查看上学年安排", color = c.primary)
                            }
                        } else {
                            TextButton(onClick = { load(prev = false) }, enabled = !loading) {
                                Text("回到本学期", color = c.primary)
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
                    val nextExam = upcoming.firstOrNull { it.startAt != null }
                        ?: upcoming.firstOrNull()
                    if (nextExam != null && filter != ExamFilter.Done) {
                        val days = ExamApi.daysUntil(nextExam.startAt, now)
                        NextExamHero(item = nextExam, days = days)
                        Spacer(Modifier.height(14.dp))
                    }
                    if (data.batchName.isNotBlank()) {
                        Text(
                            data.batchName,
                            color = ink,
                            style = MaterialTheme.typography.titleSmall,
                        )
                        Spacer(Modifier.height(6.dp))
                    }
                    if (data.fellBack) {
                        Text(
                            "正在查看上学年考试安排（非本学期）。",
                            color = muted,
                            style = MaterialTheme.typography.bodySmall,
                        )
                        TextButton(onClick = { load(prev = false) }, enabled = !loading) {
                            Text("回到本学期", color = c.primary)
                        }
                        Spacer(Modifier.height(8.dp))
                    } else {
                        TextButton(onClick = { load(prev = true) }, enabled = !loading) {
                            Text("查看上学年安排", color = c.primary)
                        }
                    }
                    if (filtered.isEmpty()) {
                        Text(
                            when (filter) {
                                ExamFilter.Upcoming -> "暂无未考安排"
                                ExamFilter.Done -> "暂无已考记录"
                                ExamFilter.All -> "暂无考试安排"
                            },
                            color = muted,
                            style = MaterialTheme.typography.bodyMedium,
                            modifier = Modifier.padding(vertical = 24.dp),
                        )
                    } else {
                        filtered.forEach { item ->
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
                    }
                    Spacer(Modifier.height(16.dp))
                }
            }
        }
    }
}

@Composable
private fun ExamFilterChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
) {
    val c = campusPalette()
    Text(
        text = label,
        modifier = Modifier
            .clip(RoundedCornerShape(999.dp))
            .clickable(onClick = onClick)
            .background(if (selected) c.primaryFill else c.surfaceLow)
            .border(
                1.dp,
                if (selected) c.primaryFill else c.outlineVariant.copy(alpha = 0.6f),
                RoundedCornerShape(999.dp),
            )
            .padding(horizontal = 12.dp, vertical = 6.dp),
        color = if (selected) Color.White else c.muted,
        style = MaterialTheme.typography.labelMedium,
        fontWeight = FontWeight.Medium,
    )
}

@Composable
private fun NextExamHero(item: ExamItem, days: Long?) {
    val c = campusPalette()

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
            .background(c.primaryFill)
            .padding(16.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                "最近一场考试",
                color = Color.White.copy(alpha = 0.92f),
                style = MaterialTheme.typography.labelLarge,
                modifier = Modifier.weight(1f),
            )
            Text(
                chip,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(Color.White.copy(alpha = 0.18f))
                    .padding(horizontal = 8.dp, vertical = 3.dp),
                color = Color.White,
                style = MaterialTheme.typography.labelSmall,
            )
        }
        Spacer(Modifier.height(8.dp))
        Text(
            item.courseName,
            color = Color.White,
            style = MaterialTheme.typography.headlineMedium,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
        )
        if (detail.isNotBlank()) {
            Spacer(Modifier.height(6.dp))
            Text(
                detail,
                color = Color.White.copy(alpha = 0.88f),
                style = MaterialTheme.typography.bodySmall,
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
    val c = campusPalette()
    val days = ExamApi.daysUntil(item.startAt, now)
    val (chip, chipBg, chipFg) = when {
        days == null -> Triple("待定", c.tileStone, c.onTileStone)
        days < 0 -> Triple("已结束", c.tileStone, c.onTileStone)
        days == 0L -> Triple("今天", c.tileAmber, c.onTileAmber)
        days == 1L -> Triple("明天", c.tileAmber, c.onTileAmber)
        else -> Triple("${days}天后", c.badgeBg, c.badgeFg)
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
                style = MaterialTheme.typography.titleMedium,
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
                style = MaterialTheme.typography.labelSmall,
            )
        }
        Spacer(Modifier.height(8.dp))
        Text(
            item.rawTime.ifBlank { "时间待定" },
            color = ink,
            style = MaterialTheme.typography.bodyMedium,
            fontWeight = FontWeight.Medium,
        )
        Spacer(Modifier.height(4.dp))
        Text(
            listOf(item.campus, item.place, item.examMethod)
                .filter { it.isNotBlank() }
                .joinToString(" · ")
                .ifBlank { "考场待定" },
            color = muted,
            style = MaterialTheme.typography.bodySmall,
        )
    }
}
