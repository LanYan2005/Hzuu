package com.hzuu.hzu_timetable.ui.theme

import android.app.Application
import androidx.compose.ui.graphics.Color
import androidx.lifecycle.AndroidViewModel
import com.hzuu.hzu_timetable.data.store.ThemeStore
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

class ThemeViewModel(application: Application) : AndroidViewModel(application) {
    private val store = ThemeStore(application)
    private val _seed = MutableStateFlow(
        runCatching { store.readSeed() }.getOrDefault(DefaultThemeSeed),
    )
    val seed: StateFlow<Color> = _seed.asStateFlow()

    fun setSeed(color: Color) {
        val normalized = runCatching {
            color.copy(alpha = 1f).asSafeThemeSeed(DefaultThemeSeed)
        }.getOrDefault(DefaultThemeSeed)
        store.saveSeed(normalized)
        _seed.value = normalized
    }
}
