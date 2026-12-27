package com.hzuu.hzu_timetable.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import com.hzuu.hzu_timetable.data.model.TimetableRepository

/** 保留枚举以兼容旧状态；首页入口已改为二级页覆盖，不再使用底部 Tab。 */
enum class CampusTab { Home, Week, Notices }

private enum class CampusOverlay { Timetable, Notices, Grades, Exams, EmptyRooms, Eval }

@Composable
fun CampusShell(
    repository: TimetableRepository,
    themeSeed: Color,
    onThemeSeedChange: (Color) -> Unit,
    onSignOut: () -> Unit,
) {
    var overlay by remember { mutableStateOf<CampusOverlay?>(null) }
    var showThemePicker by remember { mutableStateOf(false) }

    // 系统返回：先关二级页，避免直接退出 App。
    BackHandler(enabled = overlay != null) {
        overlay = null
    }

    Box(modifier = Modifier.fillMaxSize()) {
        when (overlay) {
            CampusOverlay.Timetable -> TimetableScreen(
                repository = repository,
                onBack = { overlay = null },
                onSignOut = onSignOut,
            )
            CampusOverlay.Notices -> NoticesScreen(
                repository = repository,
                onBack = { overlay = null },
                onSignOut = onSignOut,
            )
            CampusOverlay.Grades -> GradesScreen(
                repository = repository,
                onBack = { overlay = null },
                onSignOut = onSignOut,
            )
            CampusOverlay.Exams -> ExamsScreen(
                repository = repository,
                onBack = { overlay = null },
                onSignOut = onSignOut,
            )
            CampusOverlay.EmptyRooms -> EmptyRoomsScreen(
                repository = repository,
                onBack = { overlay = null },
                onSignOut = onSignOut,
            )
            CampusOverlay.Eval -> EvalScreen(
                repository = repository,
                onBack = { overlay = null },
                onSignOut = onSignOut,
            )
            null -> HomeScreen(
                repository = repository,
                onOpenTimetable = { overlay = CampusOverlay.Timetable },
                onOpenNotices = { overlay = CampusOverlay.Notices },
                onOpenGrades = { overlay = CampusOverlay.Grades },
                onOpenExams = { overlay = CampusOverlay.Exams },
                onOpenEmptyRooms = { overlay = CampusOverlay.EmptyRooms },
                onOpenEval = { overlay = CampusOverlay.Eval },
                onOpenThemePicker = { showThemePicker = true },
                onSignOut = onSignOut,
            )
        }
    }

    if (showThemePicker) {
        ThemePickerSheet(
            seed = themeSeed,
            onSeedChange = onThemeSeedChange,
            onDismiss = { showThemePicker = false },
        )
    }
}
