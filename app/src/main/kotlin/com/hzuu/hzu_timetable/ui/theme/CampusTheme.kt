package com.hzuu.hzu_timetable.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color

/**
 * 贺州学院 campus design tokens — stitch_campus_course_timetable_system/design_system.md
 * Light: _1–_7 · Dark: _8–_14
 */
data class CampusPalette(
    val isDark: Boolean,
    /** 文本 / 图标强调色（浅色酒红，深色雾玫瑰） */
    val primary: Color,
    val onPrimary: Color,
    /** 填充按钮 / 今日高亮 / 英雄卡 */
    val primaryFill: Color,
    val onPrimaryFill: Color,
    val primaryContainer: Color,
    val onPrimaryContainer: Color,
    val secondary: Color,
    val background: Color,
    val surface: Color,
    val surfaceLowest: Color,
    val surfaceLow: Color,
    val surfaceContainer: Color,
    val surfaceHigh: Color,
    val surfaceVariant: Color,
    val ink: Color,
    val muted: Color,
    val outline: Color,
    val outlineVariant: Color,
    val danger: Color,
    val badgeBg: Color,
    val badgeFg: Color,
    val tileEmerald: Color,
    val onTileEmerald: Color,
    val tileAmber: Color,
    val onTileAmber: Color,
    val tileRose: Color,
    val onTileRose: Color,
    val tileSage: Color,
    val onTileSage: Color,
    val tileStone: Color,
    val onTileStone: Color,
)

val LightCampusPalette = CampusPalette(
    isDark = false,
    primary = Color(0xFF7A3B3E),
    onPrimary = Color.White,
    primaryFill = Color(0xFF8B4A4D),
    onPrimaryFill = Color.White,
    primaryContainer = Color(0xFF9A5C5F),
    onPrimaryContainer = Color(0xFFF2DCD9),
    secondary = Color(0xFF9B4500),
    background = Color(0xFFFAF9F5),
    surface = Color(0xFFFAF9F5),
    surfaceLowest = Color(0xFFFFFFFF),
    surfaceLow = Color(0xFFF4F4F0),
    surfaceContainer = Color(0xFFEFEEEA),
    surfaceHigh = Color(0xFFE9E8E4),
    surfaceVariant = Color(0xFFF2E6E4),
    ink = Color(0xFF1B1C1A),
    muted = Color(0xFF5B403D),
    outline = Color(0xFF8F6F6C),
    outlineVariant = Color(0xFFE4BEB9),
    danger = Color(0xFFBA1A1A),
    badgeBg = Color(0xFFF0E4E2),
    badgeFg = Color(0xFF5A2E30),
    tileEmerald = Color(0xFFDDF4E8),
    onTileEmerald = Color(0xFF003823),
    tileAmber = Color(0xFFFFEDE5),
    onTileAmber = Color(0xFF532200),
    tileRose = Color(0xFFFFEDEB),
    onTileRose = Color(0xFF591B1D),
    tileSage = Color(0xFFE9F4EA),
    onTileSage = Color(0xFF29332C),
    tileStone = Color(0xFFEFEEEA),
    onTileStone = Color(0xFF2F312E),
)

val DarkCampusPalette = CampusPalette(
    isDark = true,
    primary = Color(0xFFD9B0AC),
    onPrimary = Color(0xFF4A2224),
    primaryFill = Color(0xFF8B4A4D),
    onPrimaryFill = Color.White,
    primaryContainer = Color(0xFF7A4043),
    onPrimaryContainer = Color(0xFFF0D4D0),
    secondary = Color(0xFFFFB68E),
    background = Color(0xFF121412),
    surface = Color(0xFF121412),
    surfaceLowest = Color(0xFF0D0F0D),
    surfaceLow = Color(0xFF1B1C1A),
    surfaceContainer = Color(0xFF1F201E),
    surfaceHigh = Color(0xFF292A28),
    surfaceVariant = Color(0xFF5B403D),
    ink = Color(0xFFE3E2DF),
    muted = Color(0xFFE4BEB9),
    outline = Color(0xFFAB8985),
    outlineVariant = Color(0xFF5B403D),
    danger = Color(0xFFFFB4AB),
    badgeBg = Color(0xFF152E24),
    badgeFg = Color(0xFFA8E5C7),
    tileEmerald = Color(0xFF152E24),
    onTileEmerald = Color(0xFFA8E5C7),
    tileAmber = Color(0xFF342117),
    onTileAmber = Color(0xFFFFD3B8),
    tileRose = Color(0xFF361D20),
    onTileRose = Color(0xFFFFC9CD),
    tileSage = Color(0xFF1E2B22),
    onTileSage = Color(0xFFC3DEC9),
    tileStone = Color(0xFF252624),
    onTileStone = Color(0xFFD8D9D5),
)

val LocalCampusPalette = staticCompositionLocalOf { LightCampusPalette }

/** 兼容旧引用：固定浅色常量；深色请用 [campusPalette]。 */
object CampusColors {
    val primary = LightCampusPalette.primary
    val primaryContainer = LightCampusPalette.primaryContainer
    val onPrimaryContainer = LightCampusPalette.onPrimaryContainer
    val brandFill = LightCampusPalette.primaryFill
    val brandLight = LightCampusPalette.primary
    val brandDark = DarkCampusPalette.primary
    val secondary = LightCampusPalette.secondary
    val accent = LightCampusPalette.primaryContainer
    val backgroundLight = LightCampusPalette.background
    val backgroundDark = DarkCampusPalette.background
    val surfaceLight = LightCampusPalette.surface
    val surfaceDark = DarkCampusPalette.surface
    val surfaceLowest = LightCampusPalette.surfaceLowest
    val surfaceLow = LightCampusPalette.surfaceLow
    val surfaceContainer = LightCampusPalette.surfaceContainer
    val surfaceVariant = LightCampusPalette.surfaceVariant
    val inkLight = LightCampusPalette.ink
    val inkDark = DarkCampusPalette.ink
    val mutedLight = LightCampusPalette.muted
    val mutedDark = DarkCampusPalette.muted
    val outline = LightCampusPalette.outline
    val outlineVariant = LightCampusPalette.outlineVariant
    val lineLight = LightCampusPalette.outlineVariant
    val lineDark = DarkCampusPalette.outlineVariant
    val danger = LightCampusPalette.danger
    val badgeBg = LightCampusPalette.badgeBg
    val badgeFg = LightCampusPalette.badgeFg
}

object CoursePalette {
    private val tilesLight = listOf(
        LightCampusPalette.tileEmerald to LightCampusPalette.onTileEmerald,
        LightCampusPalette.tileAmber to LightCampusPalette.onTileAmber,
        LightCampusPalette.tileRose to LightCampusPalette.onTileRose,
        LightCampusPalette.tileSage to LightCampusPalette.onTileSage,
        LightCampusPalette.tileStone to LightCampusPalette.onTileStone,
        Color(0xFFE3EEF8) to Color(0xFF1A3348),
        Color(0xFFF0E8F6) to Color(0xFF3A2448),
        Color(0xFFFFF0D9) to Color(0xFF4A3200),
    )
    private val tilesDark = listOf(
        DarkCampusPalette.tileEmerald to DarkCampusPalette.onTileEmerald,
        DarkCampusPalette.tileAmber to DarkCampusPalette.onTileAmber,
        DarkCampusPalette.tileRose to DarkCampusPalette.onTileRose,
        DarkCampusPalette.tileSage to DarkCampusPalette.onTileSage,
        DarkCampusPalette.tileStone to DarkCampusPalette.onTileStone,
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

object PeriodAxis {
    val starts = listOf(
        "08:00", "08:50", "10:00", "10:50",
        "14:00", "14:50", "15:55", "16:45",
        "19:00", "19:50", "20:45",
    )
}

private val LightColors = lightColorScheme(
    primary = LightCampusPalette.primary,
    onPrimary = LightCampusPalette.onPrimary,
    primaryContainer = LightCampusPalette.primaryContainer,
    onPrimaryContainer = LightCampusPalette.onPrimaryContainer,
    secondary = LightCampusPalette.secondary,
    background = LightCampusPalette.background,
    surface = LightCampusPalette.surface,
    surfaceVariant = LightCampusPalette.surfaceVariant,
    onBackground = LightCampusPalette.ink,
    onSurface = LightCampusPalette.ink,
    onSurfaceVariant = LightCampusPalette.muted,
    outline = LightCampusPalette.outline,
    outlineVariant = LightCampusPalette.outlineVariant,
    error = LightCampusPalette.danger,
)

private val DarkColors = darkColorScheme(
    primary = DarkCampusPalette.primary,
    onPrimary = DarkCampusPalette.onPrimary,
    primaryContainer = DarkCampusPalette.primaryContainer,
    onPrimaryContainer = DarkCampusPalette.onPrimaryContainer,
    secondary = DarkCampusPalette.secondary,
    background = DarkCampusPalette.background,
    surface = DarkCampusPalette.surface,
    surfaceVariant = DarkCampusPalette.surfaceVariant,
    onBackground = DarkCampusPalette.ink,
    onSurface = DarkCampusPalette.ink,
    onSurfaceVariant = DarkCampusPalette.muted,
    outline = DarkCampusPalette.outline,
    outlineVariant = DarkCampusPalette.outlineVariant,
    error = DarkCampusPalette.danger,
)

@Composable
@ReadOnlyComposable
fun campusPalette(): CampusPalette = LocalCampusPalette.current

@Composable
fun CampusTheme(content: @Composable () -> Unit) {
    val dark = isSystemInDarkTheme()
    val palette = if (dark) DarkCampusPalette else LightCampusPalette
    androidx.compose.runtime.CompositionLocalProvider(LocalCampusPalette provides palette) {
        MaterialTheme(
            colorScheme = if (dark) DarkColors else LightColors,
            content = content,
        )
    }
}
