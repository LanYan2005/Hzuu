package com.hzuu.hzu_timetable.data.store

import android.content.Context
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import com.hzuu.hzu_timetable.ui.theme.DefaultThemeSeed
import com.hzuu.hzu_timetable.ui.theme.asSafeThemeSeed
import com.hzuu.hzu_timetable.ui.theme.parseThemeHex
import com.hzuu.hzu_timetable.ui.theme.toThemeHex

class ThemeStore(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun readSeed(): Color {
        val raw = prefs.getString(KEY_SEED, null) ?: return DefaultThemeSeed
        return try {
            val parsed = parseThemeHex(raw)
            if (parsed == null) {
                prefs.edit().remove(KEY_SEED).apply()
                return DefaultThemeSeed
            }
            val safe = parsed.asSafeThemeSeed(DefaultThemeSeed)
            // 坏种子被替换成默认值时清掉本地缓存，避免下次再踩坑。
            if (safe.toArgb() != parsed.toArgb()) {
                prefs.edit().remove(KEY_SEED).apply()
            }
            safe
        } catch (_: Throwable) {
            prefs.edit().remove(KEY_SEED).apply()
            DefaultThemeSeed
        }
    }

    fun saveSeed(color: Color) {
        val safe = color.asSafeThemeSeed(DefaultThemeSeed)
        prefs.edit().putString(KEY_SEED, safe.toThemeHex()).apply()
    }

    companion object {
        private const val PREFS_NAME = "campus_theme_prefs"
        private const val KEY_SEED = "campus_theme_seed"
    }
}
