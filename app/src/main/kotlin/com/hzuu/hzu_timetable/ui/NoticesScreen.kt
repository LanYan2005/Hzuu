package com.hzuu.hzu_timetable.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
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
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ExperimentalMaterial3Api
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.data.model.NoticeItem
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import com.hzuu.hzu_timetable.ui.theme.campusPalette

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NoticesScreen(
    repository: TimetableRepository,
    onBack: () -> Unit,
    onSignOut: () -> Unit,
) {
    var notices by remember { mutableStateOf<List<NoticeItem>>(emptyList()) }
    var total by remember { mutableStateOf(0) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var selected by remember { mutableStateOf<NoticeItem?>(null) }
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
        runCatching { repository.fetchNotices(page = 1, pageSize = 30) }
            .onSuccess {
                notices = it.items
                total = it.total
            }
            .onFailure { error = it.message ?: "读取教务通知失败" }
        loading = false
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(paper),
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(surfaceLowest)
                .border(1.dp, outline.copy(alpha = 0.55f))
                .padding(horizontal = 16.dp, vertical = 12.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack, modifier = Modifier.size(36.dp)) {
                    Icon(
                        Icons.AutoMirrored.Filled.ArrowBack,
                        contentDescription = "返回",
                        tint = muted,
                    )
                }
                Text(
                    "教务通知",
                    fontSize = 22.sp,
                    fontWeight = FontWeight.Bold,
                    color = ink,
                    modifier = Modifier.weight(1f),
                )
                TextButton(onClick = onSignOut) {
                    Text("退出", color = c.danger, fontSize = 13.sp)
                }
            }
            Spacer(Modifier.height(4.dp))
            Text(
                when {
                    loading -> "正在读取教务通知…"
                    error != null -> "教务通知"
                    else -> "教务通知 · 共 $total 条"
                },
                color = muted,
                fontSize = 12.sp,
            )
        }

        when {
            loading && notices.isEmpty() -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator(color = c.primary)
                }
            }
            error != null && notices.isEmpty() -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(error ?: "加载失败", color = muted, fontSize = 14.sp)
                        Spacer(Modifier.height(8.dp))
                        TextButton(onClick = onSignOut) {
                            Text("重新登录", color = c.primary)
                        }
                    }
                }
            }
            notices.isEmpty() -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text("暂无教务通知", color = muted)
                }
            }
            else -> {
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .verticalScroll(rememberScrollState())
                        .padding(16.dp),
                ) {
                    notices.forEach { item ->
                        NoticeCard(
                            item = item,
                            surface = surfaceLowest,
                            outline = outline,
                            ink = ink,
                            muted = muted,
                            onClick = { selected = item },
                        )
                        Spacer(Modifier.height(10.dp))
                    }
                    Spacer(Modifier.height(12.dp))
                }
            }
        }
    }

    BackHandler(enabled = selected != null) {
        selected = null
    }

    selected?.let { item ->
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { selected = null },
            sheetState = sheetState,
            containerColor = surfaceLowest,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        ) {
            Column(
                modifier = Modifier
                    .padding(horizontal = 20.dp, vertical = 8.dp)
                    .verticalScroll(rememberScrollState()),
            ) {
                Text(item.title, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = ink)
                Spacer(Modifier.height(6.dp))
                Text(
                    buildString {
                        if (item.publishedAt.isNotBlank()) append(item.publishedAt)
                        if (item.publisher.isNotBlank()) {
                            if (isNotEmpty()) append(" · ")
                            append(item.publisher)
                        }
                    }.ifBlank { "教务通知" },
                    color = muted,
                    fontSize = 13.sp,
                )
                Spacer(Modifier.height(14.dp))
                Text(
                    item.plainBody.ifBlank { "暂无正文内容" },
                    color = ink,
                    fontSize = 14.sp,
                    lineHeight = 22.sp,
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

@Composable
private fun NoticeCard(
    item: NoticeItem,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
    onClick: () -> Unit,
) {
    val chip = when {
        item.pinned -> "置顶"
        item.unread -> "未读"
        else -> "通知"
    }
    val c = campusPalette()
    val chipBg = when {
        item.pinned -> c.tileAmber
        item.unread -> c.badgeBg
        else -> c.tileStone
    }
    val chipFg = when {
        item.pinned -> c.onTileAmber
        item.unread -> c.badgeFg
        else -> c.onTileStone
    }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(surface)
            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .padding(14.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                item.title,
                color = ink,
                fontWeight = FontWeight.SemiBold,
                fontSize = 14.sp,
                modifier = Modifier.weight(1f),
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
            Spacer(Modifier.padding(4.dp))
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
        Spacer(Modifier.height(6.dp))
        Text(
            buildString {
                if (item.publishedAt.isNotBlank()) append(item.publishedAt)
                if (item.publisher.isNotBlank()) {
                    if (isNotEmpty()) append(" · ")
                    append(item.publisher)
                }
            }.ifBlank { "点击查看详情" },
            color = muted,
            fontSize = 12.sp,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        if (item.plainBody.isNotBlank()) {
            Spacer(Modifier.height(6.dp))
            Text(
                item.plainBody,
                color = muted.copy(alpha = 0.9f),
                fontSize = 12.sp,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}
