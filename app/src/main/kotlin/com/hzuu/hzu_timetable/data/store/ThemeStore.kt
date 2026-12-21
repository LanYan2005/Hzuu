package com.hzuu.hzu_timetable.data.store

import android.content.Context
import androidx.compose.ui.graphics.Color
import com.hzuu.hzu_timetable.ui.theme.DefaultThemeSeed
import com.hzuu.hzu_timetable.ui.theme.parseThemeHex
import com.hzuu.hzu_timetable.ui.theme.toThemeHex

class ThemeStore(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun readSeed(): Color {
        val raw = prefs.getString(KEY_SEED, null) ?: return DefaultThemeSeed
        return parseThemeHex(raw) ?: DefaultThemeSeed
    }

    fun saveSeed(color: Color) {
        prefs.edit().putString(KEY_SEED, color.toThemeHex()).apply()
    }

    companion object {
        private const val PREFS_NAME = "campus_theme_prefs"
        private const val KEY_SEED = "campus_theme_seed"
    }
}
