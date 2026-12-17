package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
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
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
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
import com.hzuu.hzu_timetable.data.api.EmptyRoomApi
import com.hzuu.hzu_timetable.data.model.EmptyRoomItem
import com.hzuu.hzu_timetable.data.model.EmptyRoomQuery
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.ui.theme.CampusColors
import kotlinx.coroutines.launch
import java.time.LocalDate

@Composable
fun EmptyRoomsScreen(
    repository: TimetableRepository,
    onBack: () -> Unit,
    onSignOut: () -> Unit,
) {
    val dark = isSystemInDarkTheme()
    val paper = if (dark) CampusColors.backgroundDark else CampusColors.backgroundLight
    val surfaceLowest = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLowest
    val ink = if (dark) CampusColors.inkDark else CampusColors.inkLight
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant
    val scope = rememberCoroutineScope()

    var campusId by remember { mutableStateOf("2") }
    var week by remember { mutableIntStateOf(repository.referenceWeek) }
    var weekday by remember { mutableIntStateOf(LocalDate.now().dayOfWeek.value) }
    var periods by remember { mutableStateOf<Set<Int>>(emptySet()) }
    var rooms by remember { mutableStateOf<List<EmptyRoomItem>>(emptyList()) }
    var total by remember { mutableIntStateOf(0) }
    var page by remember { mutableIntStateOf(1) }
    var loading by remember { mutableStateOf(false) }
    var loadingMore by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<String?>(null) }
    var searched by remember { mutableStateOf(false) }

    fun currentQuery(pageNo: Int) = EmptyRoomQuery(
        campusId = campusId,
        week = week,
        weekday = weekday,
        periods = periods,
        page = pageNo,
        pageSize = 30,
    )

    fun search(reset: Boolean) {
        if (periods.isEmpty()) {
            error = "请至少选择一节课"
            return
        }
        scope.launch {
            if (reset) {
                loading = true
                error = null
                page = 1
            } else {
                loadingMore = true
            }
            val pageNo = if (reset) 1 else page + 1
            runCatching { repository.fetchEmptyRooms(currentQuery(pageNo)) }
                .onSuccess { result ->
                    searched = true
                    total = result.total
                    page = result.page
                    rooms = if (reset) result.items else rooms + result.items
                    error = null
                }
                .onFailure {
                    error = it.message ?: "查询空教室失败"
                    if (reset) {
                        rooms = emptyList()
                        total = 0
                    }
                }
            loading = false
            loadingMore = false
        }
    }

    val hasMore = rooms.size < total
    val weekdayLabels = listOf("一", "二", "三", "四", "五", "六", "日")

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
                    Text("空教室", fontSize = 22.sp, fontWeight = FontWeight.Bold, color = ink)
                    Text(
                        if (searched) "共 $total 间 · 第 $week 周周${weekdayLabels[weekday - 1]}"
                        else "按周次 / 星期 / 节次查询",
                        color = muted,
                        fontSize = 12.sp,
                    )
                }
                TextButton(onClick = onSignOut) {
                    Text("退出", color = CampusColors.danger, fontSize = 13.sp)
                }
            }
        }

        Column(
            modifier = Modifier
                .weight(1f)
                .verticalScroll(rememberScrollState())
                .padding(16.dp),
        ) {
            Text("校区", color = ink, fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                EmptyRoomApi.campuses.forEach { (id, label) ->
                    FilterChip(
                        label = label,
                        selected = campusId == id,
                        outline = outline,
                        ink = ink,
                        onClick = { campusId = id },
                    )
                }
            }

            Spacer(Modifier.height(14.dp))
            Text("教学周", color = ink, fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(
                    onClick = { if (week > 1) week -= 1 },
                    enabled = week > 1,
                ) {
                    Icon(Icons.AutoMirrored.Filled.KeyboardArrowLeft, "上一周", tint = ink)
                }
                Text(
                    "第 $week 周",
                    color = ink,
                    fontWeight = FontWeight.Medium,
                    fontSize = 15.sp,
                    modifier = Modifier.padding(horizontal = 8.dp),
                )
                IconButton(
                    onClick = { if (week < repository.weekCount) week += 1 },
                    enabled = week < repository.weekCount,
                ) {
                    Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, "下一周", tint = ink)
                }
                if (week == repository.referenceWeek) {
                    Text(
                        "本周",
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(CampusColors.badgeBg)
                            .padding(horizontal = 8.dp, vertical = 3.dp),
                        color = CampusColors.badgeFg,
                        fontSize = 11.sp,
                    )
                }
            }

            Spacer(Modifier.height(14.dp))
            Text("星期", color = ink, fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                (1..7).forEach { d ->
                    FilterChip(
                        label = "周${weekdayLabels[d - 1]}",
                        selected = weekday == d,
                        outline = outline,
                        ink = ink,
                        onClick = { weekday = d },
                    )
                }
            }

            Spacer(Modifier.height(14.dp))
            Text("节次（可多选）", color = ink, fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                (1..10).forEach { p ->
                    FilterChip(
                        label = "${p}节",
                        selected = p in periods,
                        outline = outline,
                        ink = ink,
                        onClick = {
                            periods = if (p in periods) periods - p else periods + p
                        },
                    )
                }
            }

            Spacer(Modifier.height(16.dp))
            Button(
                onClick = { search(reset = true) },
                enabled = !loading,
                modifier = Modifier.fillMaxWidth(),
                colors = ButtonDefaults.buttonColors(containerColor = CampusColors.primary),
                shape = RoundedCornerShape(12.dp),
            ) {
                if (loading) {
                    CircularProgressIndicator(
                        color = Color.White,
                        strokeWidth = 2.dp,
                        modifier = Modifier.size(18.dp),
                    )
                    Spacer(Modifier.width(8.dp))
                }
                Text(if (loading) "查询中…" else "查询空教室", color = Color.White)
            }

            Spacer(Modifier.height(16.dp))
            when {
                error != null && rooms.isEmpty() -> {
                    Text(error ?: "查询失败", color = muted, fontSize = 14.sp)
                }
                !searched && !loading -> {
                    Text(
                        "选择校区、周次、星期和节次后，点「查询空教室」。",
                        color = muted,
                        fontSize = 14.sp,
                    )
                }
                !loading && rooms.isEmpty() && searched -> {
                    Text("该条件下没有空闲教室", color = muted, fontSize = 14.sp)
                }
                else -> {
                    rooms.forEach { room ->
                        RoomCard(room, surfaceLowest, outline, ink, muted)
                        Spacer(Modifier.height(10.dp))
                    }
                    if (hasMore) {
                        TextButton(
                            onClick = { search(reset = false) },
                            enabled = !loadingMore,
                            modifier = Modifier.align(Alignment.CenterHorizontally),
                        ) {
                            Text(
                                if (loadingMore) "加载中…" else "加载更多",
                                color = CampusColors.primary,
                            )
                        }
                    }
                }
            }
            Spacer(Modifier.height(16.dp))
        }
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
    Text(
        text = label,
        modifier = Modifier
            .clip(RoundedCornerShape(999.dp))
            .clickable(onClick = onClick)
            .background(if (selected) CampusColors.primary else Color.Transparent)
            .border(
                1.dp,
                if (selected) CampusColors.primary else outline.copy(alpha = 0.6f),
                RoundedCornerShape(999.dp),
            )
            .padding(horizontal = 12.dp, vertical = 6.dp),
        color = if (selected) Color.White else ink,
        fontSize = 12.sp,
        fontWeight = FontWeight.Medium,
    )
}

@Composable
private fun RoomCard(
    room: EmptyRoomItem,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(surface)
            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
            .padding(14.dp),
    ) {
        Text(
            room.name,
            color = ink,
            fontWeight = FontWeight.SemiBold,
            fontSize = 15.sp,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        Spacer(Modifier.height(4.dp))
        Text(
            listOfNotNull(
                room.campus.takeIf { it.isNotBlank() },
                room.building.takeIf { it.isNotBlank() },
                room.category.takeIf { it.isNotBlank() },
                room.seats?.let { "${it}座" },
            ).joinToString(" · ").ifBlank { room.code.ifBlank { "教室" } },
            color = muted,
            fontSize = 12.sp,
        )
    }
}
