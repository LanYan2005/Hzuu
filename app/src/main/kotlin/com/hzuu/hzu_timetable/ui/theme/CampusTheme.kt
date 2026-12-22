package com.hzuu.hzu_timetable.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.core.graphics.ColorUtils
import kotlin.math.abs

/** 预设主题色（偏深、饱和，避免发粉发灰）。 */
data class ThemePreset(
    val id: String,
    val name: String,
    val seed: Color,
)

val ThemePresets = listOf(
    ThemePreset(id = "crimson", name = "学院红", seed = Color(0xFF93000B)),
    ThemePreset(id = "wine", name = "酒红", seed = Color(0xFF6B1E2A)),
    ThemePreset(id = "amber", name = "琥珀", seed = Color(0xFFB45309)),
    ThemePreset(id = "forest", name = "松绿", seed = Color(0xFF1B5E3B)),
    ThemePreset(id = "teal", name = "青玉", seed = Color(0xFF0F6B6B)),
    ThemePreset(id = "navy", name = "藏青", seed = Color(0xFF1E3A5F)),
    ThemePreset(id = "indigo", name = "靛蓝", seed = Color(0xFF3730A3)),
    ThemePreset(id = "slate", name = "青灰", seed = Color(0xFF3F4A5A)),
)

/** Stitch design_system.md · light.primary */
val DefaultThemeSeed = Color(0xFF93000B)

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

fun Color.toThemeHex(): String {
    val rgb = toArgb() and 0xFFFFFF
    return rgb.toString(16).padStart(6, '0').uppercase()
}

/**
 * 解析 #RRGGBB / AARRGGBB。必须走 [Color] 的 Int/ARGB 构造，
 * 不能用 Color(Long)：那是 ColorLong 编码，低 32 位会被当成 ColorSpace，启动即崩。
 */
fun parseThemeHex(raw: String): Color? {
    var s = raw.trim()
    if (s.startsWith("#")) s = s.substring(1)
    return when (s.length) {
        6 -> {
            val rgb = s.toIntOrNull(16) ?: return null
            Color(0xFF000000.toInt() or rgb)
        }
        8 -> {
            val argb = s.toLongOrNull(16)?.toInt() ?: return null
            Color(argb)
        }
        else -> null
    }
}

/** 校验主题种子是否可安全参与绘制；坏种子（旧版 ColorLong 误存）直接丢弃。 */
fun Color.asSafeThemeSeed(fallback: Color = DefaultThemeSeed): Color {
    return try {
        // 触发 ColorSpace / toArgb；非法 ColorLong 会在这里炸。
        toArgb()
        colorSpace
        this
    } catch (_: Throwable) {
        fallback
    }
}

private fun Color.toHsl(): FloatArray {
    val hsl = FloatArray(3)
    ColorUtils.colorToHSL(toArgb(), hsl)
    return hsl
}

private fun hslColor(h: Float, s: Float, l: Float): Color {
    val hue = ((h % 360f) + 360f) % 360f
    return Color(ColorUtils.HSLToColor(floatArrayOf(hue, s.coerceIn(0f, 1f), l.coerceIn(0f, 1f))))
}

private fun Color.lerp(other: Color, t: Float): Color =
    Color(ColorUtils.blendARGB(toArgb(), other.toArgb(), t.coerceIn(0f, 1f)))

private fun themeTile(
    seed: Color,
    hueShift: Float,
    dark: Boolean,
    lightSat: Float = 0.32f,
    lightLight: Float = 0.91f,
    darkSat: Float = 0.22f,
    darkLight: Float = 0.18f,
): Pair<Color, Color> {
    val base = seed.toHsl()
    val hue = (base[0] + hueShift + 360f) % 360f
    return if (!dark) {
        val bg = hslColor(hue, lightSat, lightLight)
        val fg = hslColor(hue, base[1].coerceIn(0.35f, 0.7f), 0.22f)
        bg to fg
    } else {
        val bg = hslColor(hue, darkSat, darkLight)
        val fg = hslColor(
            hue,
            base[1].coerceIn(0.3f, 0.65f),
            (1f - darkLight).coerceIn(0.72f, 0.88f),
        )
        bg to fg
    }
}

/** 按主题种子 + 明暗生成完整调色板（对齐 Flutter remake）。 */
fun buildCampusPalette(seed: Color, dark: Boolean): CampusPalette {
    val hsl = seed.toHsl()
    val deep = hslColor(
        hsl[0],
        hsl[1].coerceIn(0.45f, 0.85f),
        hsl[2].coerceIn(0.22f, 0.42f),
    )
    val deepHsl = deep.toHsl()
    val fill = hslColor(deepHsl[0], deepHsl[1], (deepHsl[2] + 0.06f).coerceIn(0f, 0.5f))
    val container = hslColor(deepHsl[0], deepHsl[1], (deepHsl[2] + 0.14f).coerceIn(0f, 0.58f))

    val rose = themeTile(deep, hueShift = 0f, dark = dark, lightSat = 0.34f)
    val amber = themeTile(deep, hueShift = 22f, dark = dark, lightSat = 0.30f, lightLight = 0.92f)
    val sage = themeTile(deep, hueShift = -32f, dark = dark, lightSat = 0.36f, lightLight = 0.90f)
    val emerald = themeTile(deep, hueShift = 42f, dark = dark, lightSat = 0.34f, lightLight = 0.90f)
    val stone = themeTile(
        deep,
        hueShift = -12f,
        dark = dark,
        lightSat = 0.16f,
        lightLight = 0.94f,
        darkSat = 0.16f,
    )

    if (!dark) {
        val soft = deep.lerp(Color(0xFFFAF9F5), 0.88f)
        val outlineSoft = deep.lerp(Color(0xFFE8E4E0), 0.55f)
        return CampusPalette(
            isDark = false,
            primary = deep,
            onPrimary = Color.White,
            primaryFill = fill,
            onPrimaryFill = Color.White,
            primaryContainer = container,
            onPrimaryContainer = deep.lerp(Color.White, 0.82f),
            secondary = Color(0xFF9B4500),
            background = Color(0xFFFAF9F5),
            surface = Color(0xFFFAF9F5),
            surfaceLowest = Color(0xFFFFFFFF),
            surfaceLow = Color(0xFFF4F4F0),
            surfaceContainer = Color(0xFFEFEEEA),
            surfaceHigh = Color(0xFFE9E8E4),
            surfaceVariant = soft,
            ink = Color(0xFF1B1C1A),
            muted = deep.lerp(Color(0xFF4A3A38), 0.35f),
            outline = deep.lerp(Color(0xFF6B5A58), 0.4f),
            outlineVariant = outlineSoft,
            danger = Color(0xFFBA1A1A),
            badgeBg = deep.lerp(Color.White, 0.88f),
            badgeFg = deep,
            tileEmerald = emerald.first,
            onTileEmerald = emerald.second,
            tileAmber = amber.first,
            onTileAmber = amber.second,
            tileRose = rose.first,
            onTileRose = rose.second,
            tileSage = sage.first,
            onTileSage = sage.second,
            tileStone = stone.first,
            onTileStone = stone.second,
        )
    }

    val lightPrimary = hslColor(
        deepHsl[0],
        hsl[1].coerceIn(0.35f, 0.7f),
        0.78f,
    )
    return CampusPalette(
        isDark = true,
        primary = lightPrimary,
        onPrimary = hslColor(deepHsl[0], deepHsl[1], 0.18f),
        primaryFill = fill,
        onPrimaryFill = Color.White,
        primaryContainer = hslColor(deepHsl[0], deepHsl[1], 0.28f),
        onPrimaryContainer = lightPrimary.lerp(Color.White, 0.35f),
        secondary = Color(0xFFFFB68E),
        background = Color(0xFF121412),
        surface = Color(0xFF121412),
        surfaceLowest = Color(0xFF0D0F0D),
        surfaceLow = Color(0xFF1B1C1A),
        surfaceContainer = Color(0xFF1F201E),
        surfaceHigh = Color(0xFF292A28),
        surfaceVariant = hslColor(deepHsl[0], deepHsl[1], 0.28f),
        ink = Color(0xFFE3E2DF),
        muted = lightPrimary.lerp(Color(0xFFE4BEB9), 0.4f),
        outline = lightPrimary.lerp(Color(0xFFAB8985), 0.35f),
        outlineVariant = hslColor(deepHsl[0], deepHsl[1], 0.28f),
        danger = Color(0xFFFFB4AB),
        badgeBg = hslColor(deepHsl[0], deepHsl[1], 0.16f),
        badgeFg = lightPrimary,
        tileEmerald = emerald.first,
        onTileEmerald = emerald.second,
        tileAmber = amber.first,
        onTileAmber = amber.second,
        tileRose = rose.first,
        onTileRose = rose.second,
        tileSage = sage.first,
        onTileSage = sage.second,
        tileStone = stone.first,
        onTileStone = stone.second,
    )
}

/** 与 stitch design_system.md 浅色 token 逐项对齐（默认学院红）。 */
val LightCampusPalette = CampusPalette(
    isDark = false,
    primary = Color(0xFF93000B),
    onPrimary = Color.White,
    primaryFill = Color(0xFFB91C1C),
    onPrimaryFill = Color.White,
    primaryContainer = Color(0xFFB91C1C),
    onPrimaryContainer = Color(0xFFFFCDC7),
    secondary = Color(0xFF9B4500),
    background = Color(0xFFFAF9F5),
    surface = Color(0xFFFAF9F5),
    surfaceLowest = Color(0xFFFFFFFF),
    surfaceLow = Color(0xFFF4F4F0),
    surfaceContainer = Color(0xFFEFEEEA),
    surfaceHigh = Color(0xFFE9E8E4),
    surfaceVariant = Color(0xFFFFDAD6),
    ink = Color(0xFF1B1C1A),
    muted = Color(0xFF5B403D),
    outline = Color(0xFF8F6F6C),
    outlineVariant = Color(0xFFE4BEB9),
    danger = Color(0xFFBA1A1A),
    badgeBg = Color(0xFFDDF4E8),
    badgeFg = Color(0xFF003823),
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

/** 与 stitch design_system.md 深色 token 逐项对齐。 */
val DarkCampusPalette = CampusPalette(
    isDark = true,
    primary = Color(0xFFFFB4AB),
    onPrimary = Color(0xFF690005),
    primaryFill = Color(0xFFB91C1C),
    onPrimaryFill = Color.White,
    primaryContainer = Color(0xFFB91C1C),
    onPrimaryContainer = Color(0xFFFFCDC7),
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
val LocalThemeSeed = staticCompositionLocalOf { DefaultThemeSeed }

/** 默认学院红用稿面色板；其它种子走动态生成。 */
fun resolveCampusPalette(seed: Color, dark: Boolean): CampusPalette {
    val rgb = runCatching { seed.toArgb() and 0xFFFFFF }.getOrDefault(0x93000B)
    val isBrand = rgb == 0x93000B || rgb == 0xB91C1C || rgb == 0x8B1A1F
    return when {
        isBrand && !dark -> LightCampusPalette
        isBrand && dark -> DarkCampusPalette
        else -> runCatching { buildCampusPalette(seed, dark) }
            .getOrElse { if (dark) DarkCampusPalette else LightCampusPalette }
    }
}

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
        Color(0xFFDDF4E8) to Color(0xFF003823),
        Color(0xFFFFEDE5) to Color(0xFF532200),
        Color(0xFFFFEDEB) to Color(0xFF591B1D),
        Color(0xFFE9F4EA) to Color(0xFF29332C),
        Color(0xFFEFEEEA) to Color(0xFF2F312E),
        Color(0xFFE3EEF8) to Color(0xFF1A3348),
        Color(0xFFF0E8F6) to Color(0xFF3A2448),
        Color(0xFFFFF0D9) to Color(0xFF4A3200),
    )
    private val tilesDark = listOf(
        Color(0xFF152E24) to Color(0xFFA8E5C7),
        Color(0xFF342117) to Color(0xFFFFD3B8),
        Color(0xFF361D20) to Color(0xFFFFC9CD),
        Color(0xFF1E2B22) to Color(0xFFC3DEC9),
        Color(0xFF252624) to Color(0xFFD8D9D5),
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
        val index = abs(indexOf(name)) % tilesLight.size
        return if (dark) tilesDark[index] else tilesLight[index]
    }
}

@Composable
@ReadOnlyComposable
fun campusPalette(): CampusPalette = LocalCampusPalette.current

@Composable
fun CampusTheme(
    seed: Color = DefaultThemeSeed,
    content: @Composable () -> Unit,
) {
    val dark = isSystemInDarkTheme()
    val safeSeed = seed.asSafeThemeSeed(DefaultThemeSeed)
    val palette = resolveCampusPalette(safeSeed, dark)
    val colors = if (dark) {
        darkColorScheme(
            primary = palette.primary,
            onPrimary = palette.onPrimary,
            primaryContainer = palette.primaryContainer,
            onPrimaryContainer = palette.onPrimaryContainer,
            secondary = palette.secondary,
            background = palette.background,
            surface = palette.surface,
            surfaceVariant = palette.surfaceVariant,
            onBackground = palette.ink,
            onSurface = palette.ink,
            onSurfaceVariant = palette.muted,
            outline = palette.outline,
            outlineVariant = palette.outlineVariant,
            error = palette.danger,
        )
    } else {
        lightColorScheme(
            primary = palette.primary,
            onPrimary = palette.onPrimary,
            primaryContainer = palette.primaryContainer,
            onPrimaryContainer = palette.onPrimaryContainer,
            secondary = palette.secondary,
            background = palette.background,
            surface = palette.surface,
            surfaceVariant = palette.surfaceVariant,
            onBackground = palette.ink,
            onSurface = palette.ink,
            onSurfaceVariant = palette.muted,
            outline = palette.outline,
            outlineVariant = palette.outlineVariant,
            error = palette.danger,
        )
    }
    CompositionLocalProvider(
        LocalCampusPalette provides palette,
        LocalThemeSeed provides safeSeed,
    ) {
        MaterialTheme(
            colorScheme = colors,
            typography = CampusTypography,
            content = content,
        )
    }
}
