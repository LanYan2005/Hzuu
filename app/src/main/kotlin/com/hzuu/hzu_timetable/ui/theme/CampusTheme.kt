package com.hzuu.hzu_timetable.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

/**
 * 贺州学院 campus design tokens — stitch_campus_course_timetable_system/design_system.md
 */
object CampusColors {
    val primary = Color(0xFF93000B)
    val primaryContainer = Color(0xFFB91C1C)
    val onPrimaryContainer = Color(0xFFFFCDC7)
    val brandFill = primaryContainer
    val brandLight = primary
    val brandDark = Color(0xFFFFB4AB)

    val secondary = Color(0xFF9B4500)
    val accent = Color(0xFFB91C1C)

    val backgroundLight = Color(0xFFFAF9F5)
    val backgroundDark = Color(0xFF121412)
    val surfaceLight = Color(0xFFFAF9F5)
    val surfaceDark = Color(0xFF121412)
    val surfaceLowest = Color(0xFFFFFFFF)
    val surfaceLow = Color(0xFFF4F4F0)
    val surfaceContainer = Color(0xFFEFEEEA)
    val surfaceVariant = Color(0xFFFFDAD6)

    val inkLight = Color(0xFF1B1C1A)
    val inkDark = Color(0xFFE3E2DF)
    val mutedLight = Color(0xFF5B403D)
    val mutedDark = Color(0xFFE4BEB9)
    val outline = Color(0xFF8F6F6C)
    val outlineVariant = Color(0xFFE4BEB9)
    val lineLight = outlineVariant
    val lineDark = Color(0xFF5B403D)
    val danger = Color(0xFFBA1A1A)

    /** 状态徽章：本周 / 已接入 等 */
    val badgeBg = Color(0xFFFFDAD6)
    val badgeFg = Color(0xFF690005)
}

object CoursePalette {
    /** Stitch tile pairs: emerald / amber / rose / sage / stone (+ extras for hash). */
    private val tilesLight = listOf(
        Color(0xFFDDF4E8) to Color(0xFF003823), // emerald
        Color(0xFFFFEDE5) to Color(0xFF532200), // amber
        Color(0xFFFFEDEB) to Color(0xFF591B1D), // rose
        Color(0xFFE9F4EA) to Color(0xFF29332C), // sage
        Color(0xFFEFEEEA) to Color(0xFF2F312E), // stone
        Color(0xFFE3EEF8) to Color(0xFF1A3348), // sky
        Color(0xFFF0E8F6) to Color(0xFF3A2448), // lilac
        Color(0xFFFFF0D9) to Color(0xFF4A3200), // sand
    )
    private val tilesDark = listOf(
        Color(0xFF1A3D2E) to Color(0xFF98E9BC),
        Color(0xFF4A2A14) to Color(0xFFFFB68D),
        Color(0xFF4A1E20) to Color(0xFFFFB3B1),
        Color(0xFF243028) to Color(0xFFC5E0C8),
        Color(0xFF2A2B28) to Color(0xFFE3E2DF),
        Color(0xFF1A2E40) to Color(0xFFA8C8E8),
        Color(0xFF322040) to Color(0xFFD4B8E8),
        Color(0xFF3A2C10) to Color(0xFFFFD89A),
    )

    fun indexOf(name: String): Int {
        var hash = 0
        for (ch in name) {
            hash = (hash * 31 + ch.code) and 0x7FFFFFFF
        }
        return hash % tilesLight.size
    }

    fun tileOf(name: String, dark: Boolean): Pair<Color, Color> {
        val index = indexOf(name) % tilesLight.size
        return if (dark) tilesDark[index] else tilesLight[index]
    }
}

/** Stitch period axis start times (rows 1–11, evening to 20:45). */
object PeriodAxis {
    val starts = listOf(
        "08:00", "08:50", "10:00", "10:50",
        "14:00", "14:50", "15:55", "16:45",
        "19:00", "19:50", "20:45",
    )
}

private val LightColors = lightColorScheme(
    primary = CampusColors.primary,
    onPrimary = Color.White,
    primaryContainer = CampusColors.primaryContainer,
    onPrimaryContainer = CampusColors.onPrimaryContainer,
    secondary = CampusColors.secondary,
    background = CampusColors.backgroundLight,
    surface = CampusColors.surfaceLight,
    surfaceVariant = CampusColors.surfaceVariant,
    onBackground = CampusColors.inkLight,
    onSurface = CampusColors.inkLight,
    onSurfaceVariant = CampusColors.mutedLight,
    outline = CampusColors.outline,
    outlineVariant = CampusColors.outlineVariant,
    error = CampusColors.danger,
)

private val DarkColors = darkColorScheme(
    primary = CampusColors.brandDark,
    onPrimary = Color(0xFF690005),
    primaryContainer = CampusColors.primaryContainer,
    onPrimaryContainer = CampusColors.onPrimaryContainer,
    secondary = Color(0xFFFFB68E),
    background = CampusColors.backgroundDark,
    surface = CampusColors.surfaceDark,
    surfaceVariant = Color(0xFF5B403D),
    onBackground = CampusColors.inkDark,
    onSurface = CampusColors.inkDark,
    onSurfaceVariant = CampusColors.mutedDark,
    outline = Color(0xFFAB8985),
    outlineVariant = Color(0xFF5B403D),
    error = Color(0xFFFFB4AB),
)

@Composable
fun CampusTheme(content: @Composable () -> Unit) {
    val dark = isSystemInDarkTheme()
    MaterialTheme(
        colorScheme = if (dark) DarkColors else LightColors,
        content = content,
    )
}
