package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.ui.theme.campusPalette

/** Stitch `_2` 添加课程弹窗（当前仅 UI，不写入教务课表）。 */
@Composable
fun AddCourseDialog(
    onDismiss: () -> Unit,
    onConfirm: () -> Unit,
) {
    val c = campusPalette()
    var name by remember { mutableStateOf("") }
    var teacher by remember { mutableStateOf("") }
    var room by remember { mutableStateOf("") }
    var time by remember { mutableStateOf("") }
    var weeks by remember { mutableStateOf("第 1–16 周") }
    val fieldColors = OutlinedTextFieldDefaults.colors(
        focusedContainerColor = c.surfaceLow,
        unfocusedContainerColor = c.surfaceLow,
        focusedBorderColor = c.primary,
        unfocusedBorderColor = c.outlineVariant,
        cursorColor = c.primary,
        focusedTextColor = c.ink,
        unfocusedTextColor = c.ink,
    )
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = c.surfaceLowest,
        title = {
            Text(
                "添加新课程",
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                color = c.ink,
            )
        },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    "当前为界面预览；自定义课程写入课表将在后续版本开放。",
                    color = c.muted,
                    fontSize = 12.sp,
                )
                OutlinedTextField(
                    value = name,
                    onValueChange = { name = it },
                    label = { Text("课程名称") },
                    placeholder = { Text("例如：编译原理") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(12.dp),
                    colors = fieldColors,
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(
                        value = teacher,
                        onValueChange = { teacher = it },
                        label = { Text("任课教师") },
                        singleLine = true,
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(12.dp),
                        colors = fieldColors,
                    )
                    OutlinedTextField(
                        value = room,
                        onValueChange = { room = it },
                        label = { Text("上课教室") },
                        singleLine = true,
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(12.dp),
                        colors = fieldColors,
                    )
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(
                        value = time,
                        onValueChange = { time = it },
                        label = { Text("上课时间") },
                        singleLine = true,
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(12.dp),
                        colors = fieldColors,
                    )
                    OutlinedTextField(
                        value = weeks,
                        onValueChange = { weeks = it },
                        label = { Text("上课周次") },
                        singleLine = true,
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(12.dp),
                        colors = fieldColors,
                    )
                }
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("取消", color = c.muted, fontWeight = FontWeight.SemiBold)
            }
        },
        confirmButton = {
            TextButton(onClick = onConfirm) {
                Text("添加", color = c.primary, fontWeight = FontWeight.SemiBold)
            }
        },
    )
}
