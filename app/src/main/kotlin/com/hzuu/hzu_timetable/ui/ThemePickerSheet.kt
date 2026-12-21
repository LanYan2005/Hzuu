package com.hzuu.hzu_timetable.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.graphics.ColorUtils
import com.hzuu.hzu_timetable.ui.theme.ThemePreset
import com.hzuu.hzu_timetable.ui.theme.ThemePresets
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import com.hzuu.hzu_timetable.ui.theme.parseThemeHex
import com.hzuu.hzu_timetable.ui.theme.toThemeHex

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ThemePickerSheet(
    seed: Color,
    onSeedChange: (Color) -> Unit,
    onDismiss: () -> Unit,
) {
    val c = campusPalette()
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = c.surfaceLowest,
        shape = RoundedCornerShape(topStart = 20.dp, topEnd = 20.dp),
    ) {
        ThemePickerBody(
            initialSeed = seed,
            currentSeed = seed,
            onApply = onSeedChange,
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ThemePickerBody(
    initialSeed: Color,
    currentSeed: Color,
    onApply: (Color) -> Unit,
) {
    val c = campusPalette()
    val initialHsl = remember(initialSeed) {
        FloatArray(3).also { ColorUtils.colorToHSL(initialSeed.toArgb(), it) }
    }
    var hue by remember { mutableFloatStateOf(initialHsl[0]) }
    var sat by remember {
        mutableFloatStateOf(initialHsl[1].coerceIn(0.35f, 0.9f))
    }
    var light by remember {
        mutableFloatStateOf(initialHsl[2].coerceIn(0.2f, 0.45f))
    }
    var hex by remember { mutableStateOf(initialSeed.toThemeHex()) }

    val custom = remember(hue, sat, light) {
        Color(ColorUtils.HSLToColor(floatArrayOf(hue, sat, light)))
    }

    fun applyColor(color: Color) {
        onApply(color.copy(alpha = 1f))
        val hsl = FloatArray(3)
        ColorUtils.colorToHSL(color.toArgb(), hsl)
        hue = hsl[0]
        sat = hsl[1].coerceIn(0.35f, 0.9f)
        light = hsl[2].coerceIn(0.2f, 0.45f)
        hex = color.toThemeHex()
    }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(horizontal = 20.dp)
            .padding(bottom = 16.dp),
    ) {
        Text(
            "主题色",
            color = c.ink,
            fontSize = 18.sp,
            fontWeight = FontWeight.Bold,
        )
        Spacer(Modifier.height(4.dp))
        Text(
            "选择预设或自定义颜色，立即应用到全站按钮与强调色。",
            color = c.muted,
            fontSize = 12.sp,
            lineHeight = 16.sp,
        )
        Spacer(Modifier.height(16.dp))

        FlowRow(
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            ThemePresets.forEach { preset ->
                PresetChip(
                    preset = preset,
                    selected = (currentSeed.toArgb() and 0xFFFFFF) ==
                        (preset.seed.toArgb() and 0xFFFFFF),
                    onTap = { applyColor(preset.seed) },
                )
            }
        }

        Spacer(Modifier.height(20.dp))
        Text(
            "自定义",
            color = c.ink,
            fontSize = 14.sp,
            fontWeight = FontWeight.SemiBold,
        )
        Spacer(Modifier.height(10.dp))

        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(44.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(custom)
                    .border(1.dp, c.outlineVariant, RoundedCornerShape(12.dp)),
            )
            Spacer(Modifier.width(12.dp))
            OutlinedTextField(
                value = hex,
                onValueChange = { raw ->
                    hex = raw.filter { it.isDigit() || it in 'a'..'f' || it in 'A'..'F' }
                        .take(6)
                        .uppercase()
                },
                modifier = Modifier.weight(1f),
                singleLine = true,
                prefix = { Text("#", color = c.muted) },
                placeholder = { Text("8B1A1F", color = c.muted.copy(alpha = 0.6f)) },
                keyboardOptions = KeyboardOptions(
                    capitalization = KeyboardCapitalization.Characters,
                    imeAction = ImeAction.Done,
                ),
                keyboardActions = KeyboardActions(
                    onDone = { parseThemeHex(hex)?.let(::applyColor) },
                ),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedContainerColor = c.surfaceLow,
                    unfocusedContainerColor = c.surfaceLow,
                    focusedBorderColor = c.primary,
                    unfocusedBorderColor = c.outlineVariant,
                    focusedTextColor = c.ink,
                    unfocusedTextColor = c.ink,
                    cursorColor = c.primary,
                ),
            )
            Spacer(Modifier.width(8.dp))
            Button(
                onClick = { applyColor(custom) },
                colors = ButtonDefaults.buttonColors(
                    containerColor = c.primary,
                    contentColor = c.onPrimary,
                ),
                shape = RoundedCornerShape(12.dp),
                modifier = Modifier.height(44.dp),
            ) {
                Text("应用")
            }
        }

        Spacer(Modifier.height(8.dp))
        ThemeSlider("色相", hue, 0f, 360f, c) { hue = it }
        ThemeSlider("饱和", sat, 0.35f, 0.9f, c) { sat = it }
        ThemeSlider("明度", light, 0.18f, 0.48f, c) { light = it }
    }
}

@Composable
private fun ThemeSlider(
    label: String,
    value: Float,
    min: Float,
    max: Float,
    c: com.hzuu.hzu_timetable.ui.theme.CampusPalette,
    onChange: (Float) -> Unit,
) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            label,
            color = c.muted,
            fontSize = 12.sp,
            modifier = Modifier.width(36.dp),
        )
        Slider(
            value = value.coerceIn(min, max),
            onValueChange = onChange,
            valueRange = min..max,
            modifier = Modifier.weight(1f),
            colors = SliderDefaults.colors(
                thumbColor = c.primary,
                activeTrackColor = c.primary,
                inactiveTrackColor = c.outlineVariant,
            ),
        )
    }
}

@Composable
private fun PresetChip(
    preset: ThemePreset,
    selected: Boolean,
    onTap: () -> Unit,
) {
    val c = campusPalette()
    Column(
        modifier = Modifier
            .width(76.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(c.surfaceLow)
            .border(
                width = if (selected) 2.dp else 1.dp,
                color = if (selected) c.primary else c.outlineVariant,
                shape = RoundedCornerShape(12.dp),
            )
            .clickable(onClick = onTap)
            .padding(8.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Box(
            modifier = Modifier
                .size(28.dp)
                .clip(CircleShape)
                .background(preset.seed)
                .border(1.dp, Color.White.copy(alpha = 0.15f), CircleShape),
        )
        Spacer(Modifier.height(6.dp))
        Text(
            preset.name,
            color = c.ink,
            fontSize = 11.sp,
            fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Medium,
        )
    }
}
