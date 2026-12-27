package com.hzuu.hzu_timetable.ui

import androidx.activity.compose.BackHandler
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
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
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
import com.hzuu.hzu_timetable.data.api.EvalApi
import com.hzuu.hzu_timetable.data.model.EvalCourse
import com.hzuu.hzu_timetable.data.model.EvalForm
import com.hzuu.hzu_timetable.data.model.EvalPage
import com.hzuu.hzu_timetable.data.model.EvalStatus
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import kotlinx.coroutines.launch
import java.util.Locale

@Composable
fun EvalScreen(
    repository: TimetableRepository,
    onBack: () -> Unit,
    onSignOut: () -> Unit,
) {
    var page by remember { mutableStateOf<EvalPage?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var selectedCourse by remember { mutableStateOf<EvalCourse?>(null) }
    val scope = rememberCoroutineScope()
    val c = campusPalette()
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant

    fun loadList() {
        scope.launch {
            loading = true
            error = null
            runCatching { repository.fetchEvalPage() }
                .onSuccess { page = it }
                .onFailure {
                    error = it.message ?: "读取评教列表失败"
                    page = null
                }
            loading = false
        }
    }

    LaunchedEffect(repository) {
        loadList()
    }

    BackHandler(enabled = selectedCourse != null) {
        selectedCourse = null
    }

    val course = selectedCourse
    if (course != null) {
        EvalDetailScreen(
            repository = repository,
            course = course,
            onBack = { selectedCourse = null },
            onSignOut = onSignOut,
            onDone = {
                selectedCourse = null
                loadList()
            },
        )
        return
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
                        "学生评教",
                        fontSize = 22.sp,
                        fontWeight = FontWeight.Bold,
                        color = ink,
                    )
                    Text(
                        when {
                            loading -> "正在读取…"
                            data != null -> "未评 ${data.stats.pending} · 已保存 ${data.stats.saved} · 已提交 ${data.stats.submitted}"
                            else -> "教学评价"
                        },
                        color = muted,
                        fontSize = 12.sp,
                    )
                }
                TextButton(onClick = onSignOut) {
                    Text("退出", color = c.danger, fontSize = 13.sp)
                }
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
                        TextButton(onClick = { loadList() }) {
                            Text("重试", color = c.primary)
                        }
                        TextButton(onClick = onSignOut) {
                            Text("重新登录", color = c.danger)
                        }
                    }
                }
            }
            data == null || data.items.isEmpty() -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text("暂无评教课程", color = muted, fontSize = 15.sp)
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
                            .background(c.primaryFill)
                            .padding(vertical = 16.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        SummaryCell("未评", "${data.stats.pending}", Modifier.weight(1f))
                        Box(
                            modifier = Modifier
                                .width(1.dp)
                                .height(40.dp)
                                .background(Color.White.copy(alpha = 0.2f)),
                        )
                        SummaryCell("已保存", "${data.stats.saved}", Modifier.weight(1f))
                        Box(
                            modifier = Modifier
                                .width(1.dp)
                                .height(40.dp)
                                .background(Color.White.copy(alpha = 0.2f)),
                        )
                        SummaryCell("已提交", "${data.stats.submitted}", Modifier.weight(1f))
                    }
                    Spacer(Modifier.height(14.dp))
                    data.items.forEach { item ->
                        EvalCourseCard(
                            item = item,
                            surface = surfaceLowest,
                            outline = outline,
                            ink = ink,
                            muted = muted,
                            onClick = { selectedCourse = item },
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
private fun EvalDetailScreen(
    repository: TimetableRepository,
    course: EvalCourse,
    onBack: () -> Unit,
    onSignOut: () -> Unit,
    onDone: () -> Unit,
) {
    var form by remember { mutableStateOf<EvalForm?>(null) }
    var loading by remember { mutableStateOf(true) }
    var saving by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<String?>(null) }
    var actionMessage by remember { mutableStateOf<String?>(null) }
    var comment by remember { mutableStateOf("") }
    val answers = remember { mutableStateMapOf<String, String>() }
    val scope = rememberCoroutineScope()
    val c = campusPalette()
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant

    LaunchedEffect(course.teachingClassId, course.teacherId) {
        loading = true
        error = null
        actionMessage = null
        runCatching { repository.fetchEvalForm(course) }
            .onSuccess { loaded ->
                form = loaded
                comment = loaded.comment
                answers.clear()
                loaded.questions.forEach { q ->
                    q.selectedGradeItemId?.let { answers[q.indicatorId] = it }
                }
            }
            .onFailure {
                error = it.message ?: "加载问卷失败"
                form = null
            }
        loading = false
    }

    fun persist(submit: Boolean) {
        val current = form ?: return
        if (current.readonly) return
        scope.launch {
            saving = true
            actionMessage = null
            error = null
            val snapshot = answers.toMap()
            runCatching {
                if (submit) {
                    repository.submitEval(current, snapshot, comment)
                } else {
                    repository.saveEval(current, snapshot, comment)
                }
            }.onSuccess {
                actionMessage = it
                onDone()
            }.onFailure {
                error = it.message ?: if (submit) "提交失败" else "保存失败"
            }
            saving = false
        }
    }

    val current = form
    val score = remember(current, answers.toMap()) {
        current?.let { EvalApi.computeScore(it, answers.toMap()) }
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
                IconButton(
                    onClick = onBack,
                    modifier = Modifier.size(36.dp),
                    enabled = !saving,
                ) {
                    Icon(
                        Icons.AutoMirrored.Filled.ArrowBack,
                        contentDescription = "返回",
                        tint = muted,
                    )
                }
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        course.courseName,
                        fontSize = 18.sp,
                        fontWeight = FontWeight.Bold,
                        color = ink,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                    Text(
                        listOf(course.teacherName, course.className)
                            .filter { it.isNotBlank() }
                            .joinToString(" · ")
                            .ifBlank { "评教问卷" },
                        color = muted,
                        fontSize = 12.sp,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
                TextButton(onClick = onSignOut, enabled = !saving) {
                    Text("退出", color = c.danger, fontSize = 13.sp)
                }
            }
        }

        when {
            loading && current == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator(color = c.primary)
                }
            }
            error != null && current == null -> {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(error ?: "加载失败", color = muted, modifier = Modifier.padding(horizontal = 24.dp))
                        Spacer(Modifier.height(8.dp))
                        TextButton(onClick = onBack) {
                            Text("返回列表", color = c.primary)
                        }
                    }
                }
            }
            current != null -> {
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .verticalScroll(rememberScrollState())
                        .padding(16.dp),
                ) {
                    if (current.readonly) {
                        Text(
                            "该课程已提交，仅可查看。",
                            color = muted,
                            fontSize = 13.sp,
                        )
                        Spacer(Modifier.height(10.dp))
                    }
                    current.categories.forEach { category ->
                        Text(
                            category.title,
                            color = ink,
                            fontWeight = FontWeight.SemiBold,
                            fontSize = 15.sp,
                        )
                        Spacer(Modifier.height(8.dp))
                        category.questions.forEach { question ->
                            QuestionBlock(
                                title = question.title,
                                required = question.required,
                                options = question.options.map { it.label to it.gradeItemId },
                                selectedId = answers[question.indicatorId],
                                enabled = !current.readonly && !saving,
                                ink = ink,
                                muted = muted,
                                outline = outline,
                                surface = surfaceLowest,
                                primary = c.primary,
                                onSelect = { answers[question.indicatorId] = it },
                            )
                            Spacer(Modifier.height(12.dp))
                        }
                        Spacer(Modifier.height(6.dp))
                    }

                    Text("评语（可选）", color = ink, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                    Spacer(Modifier.height(6.dp))
                    OutlinedTextField(
                        value = comment,
                        onValueChange = { if (it.length <= 500) comment = it },
                        enabled = !current.readonly && !saving,
                        modifier = Modifier.fillMaxWidth(),
                        minLines = 3,
                        maxLines = 6,
                        placeholder = { Text("请输入评语（500字以内）", color = muted) },
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedBorderColor = c.primary,
                            unfocusedBorderColor = outline,
                            focusedTextColor = ink,
                            unfocusedTextColor = ink,
                        ),
                    )

                    if (score != null) {
                        Spacer(Modifier.height(10.dp))
                        Text(
                            "当前得分 ${String.format(Locale.US, "%.2f", score)}",
                            color = muted,
                            fontSize = 12.sp,
                        )
                    }
                    if (error != null) {
                        Spacer(Modifier.height(8.dp))
                        Text(error ?: "", color = c.danger, fontSize = 13.sp)
                    }
                    if (actionMessage != null) {
                        Spacer(Modifier.height(8.dp))
                        Text(actionMessage ?: "", color = c.primary, fontSize = 13.sp)
                    }
                    Spacer(Modifier.height(16.dp))
                }

                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(surfaceLowest)
                        .border(1.dp, outline.copy(alpha = 0.45f))
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    ActionButton(
                        text = if (saving) "处理中…" else "保存",
                        enabled = !current.readonly && !saving,
                        filled = false,
                        modifier = Modifier.weight(1f),
                        onClick = { persist(submit = false) },
                    )
                    ActionButton(
                        text = if (saving) "处理中…" else "提交",
                        enabled = !current.readonly && !saving,
                        filled = true,
                        modifier = Modifier.weight(1f),
                        onClick = { persist(submit = true) },
                    )
                }
            }
        }
    }
}

@Composable
private fun SummaryCell(label: String, value: String, modifier: Modifier = Modifier) {
    Column(modifier = modifier, horizontalAlignment = Alignment.CenterHorizontally) {
        Text(label, color = Color.White.copy(alpha = 0.85f), fontSize = 12.sp)
        Spacer(Modifier.height(4.dp))
        Text(value, color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun EvalCourseCard(
    item: EvalCourse,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
    onClick: () -> Unit,
) {
    val c = campusPalette()
    val (chipText, chipColor) = when (item.status) {
        EvalStatus.Pending -> "未评" to c.danger
        EvalStatus.Saved -> "已保存" to c.primary
        EvalStatus.Submitted -> "已提交" to muted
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
                    listOf(item.teacherName, item.className, item.place)
                        .filter { it.isNotBlank() }
                        .joinToString(" · ")
                        .ifBlank { "评教课程" },
                    color = muted,
                    fontSize = 12.sp,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                )
            }
            Spacer(Modifier.width(10.dp))
            Text(
                chipText,
                color = chipColor,
                fontSize = 13.sp,
                fontWeight = FontWeight.SemiBold,
            )
        }
    }
}

@Composable
private fun QuestionBlock(
    title: String,
    required: Boolean,
    options: List<Pair<String, String>>,
    selectedId: String?,
    enabled: Boolean,
    ink: Color,
    muted: Color,
    outline: Color,
    surface: Color,
    primary: Color,
    onSelect: (String) -> Unit,
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(surface)
            .border(1.dp, outline.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
            .padding(12.dp),
    ) {
        Text(
            if (required) "* $title" else title,
            color = ink,
            fontSize = 13.sp,
            lineHeight = 18.sp,
        )
        Spacer(Modifier.height(10.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            options.forEach { (label, id) ->
                val selected = selectedId == id
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(10.dp))
                        .background(if (selected) primary.copy(alpha = 0.16f) else Color.Transparent)
                        .border(
                            1.dp,
                            if (selected) primary else outline.copy(alpha = 0.7f),
                            RoundedCornerShape(10.dp),
                        )
                        .clickable(enabled = enabled) { onSelect(id) }
                        .padding(vertical = 10.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        label,
                        color = if (selected) primary else muted,
                        fontSize = 12.sp,
                        fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
                    )
                }
            }
        }
    }
}

@Composable
private fun ActionButton(
    text: String,
    enabled: Boolean,
    filled: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val c = campusPalette()
    val bg = when {
        !enabled -> c.outlineVariant.copy(alpha = 0.35f)
        filled -> c.primary
        else -> Color.Transparent
    }
    val fg = when {
        !enabled -> c.muted
        filled -> Color.White
        else -> c.primary
    }
    Box(
        modifier = modifier
            .height(44.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(bg)
            .border(
                1.dp,
                if (filled) Color.Transparent else c.primary.copy(alpha = if (enabled) 0.8f else 0.3f),
                RoundedCornerShape(12.dp),
            )
            .clickable(enabled = enabled, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Text(text, color = fg, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
    }
}
