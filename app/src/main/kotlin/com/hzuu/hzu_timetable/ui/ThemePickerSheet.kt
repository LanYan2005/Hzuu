package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import com.hzuu.hzu_timetable.ui.theme.CampusMonoFont
import com.hzuu.hzu_timetable.ui.theme.ThemePresets
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import com.hzuu.hzu_timetable.ui.theme.parseThemeHex
import com.hzuu.hzu_timetable.ui.theme.toThemeHex

/** Stitch `_4` 主题调色盘 */
@Composable
fun ThemePickerSheet(
    seed: Color,
    onSeedChange: (Color) -> Unit,
    onDismiss: () -> Unit,
) {
    val c = campusPalette()
    var draft by remember(seed) { mutableStateOf(seed) }
    var hex by remember(seed) { mutableStateOf(seed.toThemeHex()) }

    fun select(color: Color) {
        val next = color.copy(alpha = 1f)
        draft = next
        hex = next.toThemeHex()
        onSeedChange(next)
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = c.surfaceLowest,
        shape = RoundedCornerShape(16.dp),
        title = {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.Top,
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        "主题调色盘",
                        style = MaterialTheme.typography.headlineMedium,
                        color = c.ink,
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "选择你喜欢的首页强调色",
                        style = MaterialTheme.typography.bodySmall,
                        color = c.muted,
                    )
                }
                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier.size(32.dp),
                ) {
                    Icon(
                        Icons.Filled.Close,
                        contentDescription = "关闭",
                        tint = c.muted,
                        modifier = Modifier.size(20.dp),
                    )
                }
            }
        },
        text = {
            Column {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    ThemePresets.forEach { preset ->
                        val selected = (draft.toArgb() and 0xFFFFFF) ==
                            (preset.seed.toArgb() and 0xFFFFFF)
                        Column(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(10.dp))
                                .background(
                                    if (selected) c.surfaceLow else Color.Transparent,
                                )
                                .border(
                                    width = if (selected) 1.5.dp else 1.dp,
                                    color = if (selected) c.primary else Color.Transparent,
                                    shape = RoundedCornerShape(10.dp),
                                )
                                .clickable { select(preset.seed) }
                                .padding(vertical = 8.dp, horizontal = 2.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(32.dp)
                                    .clip(CircleShape)
                                    .background(preset.seed),
                                contentAlignment = Alignment.Center,
                            ) {
                                if (selected) {
                                    Icon(
                                        Icons.Filled.Check,
                                        contentDescription = null,
                                        tint = if (preset.seed.luminance() > 0.55f) {
                                            Color(0xFF1B1C1A)
                                        } else {
                                            Color.White
                                        },
                                        modifier = Modifier.size(16.dp),
                                    )
                                }
                            }
                            Spacer(Modifier.height(6.dp))
                            Text(
                                preset.name,
                                style = MaterialTheme.typography.labelSmall,
                                color = c.ink,
                                fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Medium,
                            )
                        }
                    }
                }

                Spacer(Modifier.height(16.dp))

                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(c.surfaceLow)
                        .border(1.dp, c.outlineVariant.copy(alpha = 0.55f), RoundedCornerShape(12.dp))
                        .padding(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            "自定义颜色",
                            style = MaterialTheme.typography.titleSmall,
                            color = c.ink,
                        )
                        Spacer(Modifier.height(2.dp))
                        Text(
                            "#${draft.toThemeHex()}",
                            style = MaterialTheme.typography.labelSmall.copy(
                                fontFamily = CampusMonoFont,
                            ),
                            color = c.muted,
                        )
                    }
                    OutlinedTextField(
                        value = hex,
                        onValueChange = { raw ->
                            hex = raw.filter { it.isDigit() || it in 'a'..'f' || it in 'A'..'F' }
                                .take(6)
                                .uppercase()
                        },
                        modifier = Modifier.width(108.dp),
                        singleLine = true,
                        prefix = { Text("#", color = c.muted) },
                        keyboardOptions = KeyboardOptions(
                            capitalization = KeyboardCapitalization.Characters,
                            imeAction = ImeAction.Done,
                        ),
                        keyboardActions = KeyboardActions(
                            onDone = { parseThemeHex(hex)?.let(::select) },
                        ),
                        shape = RoundedCornerShape(999.dp),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedContainerColor = c.surfaceLowest,
                            unfocusedContainerColor = c.surfaceLowest,
                            focusedBorderColor = c.primary,
                            unfocusedBorderColor = c.outlineVariant,
                            focusedTextColor = c.ink,
                            unfocusedTextColor = c.ink,
                            cursorColor = c.primary,
                        ),
                    )
                    Spacer(Modifier.width(6.dp))
                    Text(
                        "选色",
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(c.surfaceLowest)
                            .border(1.dp, c.outlineVariant, RoundedCornerShape(999.dp))
                            .clickable { parseThemeHex(hex)?.let(::select) }
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        color = c.ink,
                        style = MaterialTheme.typography.labelMedium,
                    )
                }
            }
        },
        confirmButton = {
            Button(
                onClick = onDismiss,
                shape = RoundedCornerShape(999.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = c.primaryFill,
                    contentColor = Color.White,
                ),
            ) {
                Text(
                    "完成",
                    style = MaterialTheme.typography.labelLarge,
                    color = Color.White,
                )
            }
        },
    )
}
