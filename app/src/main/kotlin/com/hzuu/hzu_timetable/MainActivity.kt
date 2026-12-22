package com.hzuu.hzu_timetable

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.hzuu.hzu_timetable.ui.AppScreen
import com.hzuu.hzu_timetable.ui.AppViewModel
import com.hzuu.hzu_timetable.ui.CampusShell
import com.hzuu.hzu_timetable.ui.LoginScreen
import com.hzuu.hzu_timetable.ui.theme.CampusTheme
import com.hzuu.hzu_timetable.ui.theme.ThemeViewModel
import com.hzuu.hzu_timetable.ui.theme.campusPalette

class MainActivity : ComponentActivity() {
    private val viewModel: AppViewModel by viewModels()
    private val themeViewModel: ThemeViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val seed by themeViewModel.seed.collectAsStateWithLifecycle()
            CampusTheme(seed = seed) {
                val bg = runCatching { campusPalette().background }
                    .getOrElse { Color(0xFFFAF9F5) }
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = bg,
                ) {
                    HzuApp(
                        viewModel = viewModel,
                        themeSeed = seed,
                        onThemeSeedChange = themeViewModel::setSeed,
                    )
                }
            }
        }
    }
}

@Composable
private fun HzuApp(
    viewModel: AppViewModel,
    themeSeed: Color,
    onThemeSeedChange: (Color) -> Unit,
) {
    val state by viewModel.state.collectAsStateWithLifecycle()

    // 无底部导航后，校园页与登录页一样吃完整 safeDrawing。
    val insets = WindowInsets.safeDrawing
    Scaffold(
        contentWindowInsets = insets,
        containerColor = campusPalette().background,
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding),
        ) {
            when {
                state.restoring -> {
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        CircularProgressIndicator(color = campusPalette().primaryFill)
                    }
                }
                state.screen == AppScreen.Login -> {
                    LoginScreen(
                        state = state,
                        onRememberChange = viewModel::updateRemember,
                        onSignIn = { account, password -> viewModel.signIn(account, password) },
                    )
                }
                state.screen == AppScreen.Campus -> {
                    CampusShell(
                        repository = viewModel.repository(),
                        themeSeed = themeSeed,
                        onThemeSeedChange = onThemeSeedChange,
                        onSignOut = viewModel::signOut,
                    )
                }
            }
        }
    }
}
