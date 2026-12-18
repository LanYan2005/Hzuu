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
import androidx.compose.foundation.layout.statusBars
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.hzuu.hzu_timetable.ui.AppScreen
import com.hzuu.hzu_timetable.ui.AppViewModel
import com.hzuu.hzu_timetable.ui.CampusShell
import com.hzuu.hzu_timetable.ui.LoginScreen
import com.hzuu.hzu_timetable.ui.theme.campusPalette
import com.hzuu.hzu_timetable.ui.theme.CampusTheme

class MainActivity : ComponentActivity() {
    private val viewModel: AppViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            CampusTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    HzuApp(viewModel)
                }
            }
        }
    }
}

@Composable
private fun HzuApp(viewModel: AppViewModel) {
    val state by viewModel.state.collectAsStateWithLifecycle()

    // 登录页吃完整 safeDrawing；校园主界面只避让状态栏，底栏自己吃导航条 inset，避免双重留白。
    val insets = when (state.screen) {
        AppScreen.Campus -> WindowInsets.statusBars
        else -> WindowInsets.safeDrawing
    }
    Scaffold(contentWindowInsets = insets) { padding ->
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
                        tab = state.campusTab,
                        onTabChange = viewModel::selectCampusTab,
                        onSignOut = viewModel::signOut,
                    )
                }
            }
        }
    }
}
