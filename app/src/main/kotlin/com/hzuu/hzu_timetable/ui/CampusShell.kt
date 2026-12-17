package com.hzuu.hzu_timetable.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CalendarViewWeek
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.outlined.CalendarViewWeek
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hzuu.hzu_timetable.data.model.TimetableRepository
import com.hzuu.hzu_timetable.ui.theme.CampusColors

enum class CampusTab { Home, Week, Notices }

private enum class CampusOverlay { Grades, Exams, EmptyRooms }

@Composable
fun CampusShell(
    repository: TimetableRepository,
    tab: CampusTab,
    onTabChange: (CampusTab) -> Unit,
    onSignOut: () -> Unit,
) {
    var overlay by remember { mutableStateOf<CampusOverlay?>(null) }
    val dark = isSystemInDarkTheme()
    val barBg = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLowest
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight

    // 系统返回：先关二级页，再回首页，避免直接退出 App。
    BackHandler(enabled = overlay != null) {
        overlay = null
    }
    BackHandler(enabled = overlay == null && tab != CampusTab.Home) {
        onTabChange(CampusTab.Home)
    }

    Column(modifier = Modifier.fillMaxSize()) {
        Box(modifier = Modifier.weight(1f).fillMaxWidth()) {
            when (overlay) {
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
                null -> when (tab) {
                    CampusTab.Home -> HomeScreen(
                        repository = repository,
                        onOpenTimetable = { onTabChange(CampusTab.Week) },
                        onOpenNotices = { onTabChange(CampusTab.Notices) },
                        onOpenGrades = { overlay = CampusOverlay.Grades },
                        onOpenExams = { overlay = CampusOverlay.Exams },
                        onOpenEmptyRooms = { overlay = CampusOverlay.EmptyRooms },
                        onSignOut = onSignOut,
                    )
                    CampusTab.Week -> TimetableScreen(
                        repository = repository,
                        onBack = null,
                        onSignOut = onSignOut,
                    )
                    CampusTab.Notices -> NoticesScreen(
                        repository = repository,
                        onSignOut = onSignOut,
                    )
                }
            }
        }

        if (overlay == null) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(barBg)
                    .border(width = 1.dp, color = outline.copy(alpha = 0.55f))
                    .navigationBarsPadding()
                    .padding(horizontal = 8.dp, vertical = 4.dp),
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceEvenly,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    NavItem(
                        label = "首页",
                        selected = tab == CampusTab.Home,
                        selectedIcon = Icons.Filled.Home,
                        unselectedIcon = Icons.Outlined.Home,
                        active = CampusColors.primary,
                        inactive = muted,
                        onClick = { onTabChange(CampusTab.Home) },
                    )
                    NavItem(
                        label = "课表",
                        selected = tab == CampusTab.Week,
                        selectedIcon = Icons.Filled.CalendarViewWeek,
                        unselectedIcon = Icons.Outlined.CalendarViewWeek,
                        active = CampusColors.primary,
                        inactive = muted,
                        onClick = { onTabChange(CampusTab.Week) },
                    )
                    NavItem(
                        label = "消息",
                        selected = tab == CampusTab.Notices,
                        selectedIcon = Icons.Filled.Notifications,
                        unselectedIcon = Icons.Outlined.Notifications,
                        active = CampusColors.primary,
                        inactive = muted,
                        onClick = { onTabChange(CampusTab.Notices) },
                    )
                }
            }
        }
    }
}

@Composable
private fun NavItem(
    label: String,
    selected: Boolean,
    selectedIcon: ImageVector,
    unselectedIcon: ImageVector,
    active: Color,
    inactive: Color,
    onClick: () -> Unit,
) {
    val color = if (selected) active else inactive
    Column(
        modifier = Modifier
            .clickable(
                indication = null,
                interactionSource = remember { MutableInteractionSource() },
                onClick = onClick,
            )
            .padding(horizontal = 10.dp, vertical = 2.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Icon(
            imageVector = if (selected) selectedIcon else unselectedIcon,
            contentDescription = label,
            tint = color,
            modifier = Modifier.size(20.dp),
        )
        Text(
            text = label,
            color = color,
            fontSize = 10.sp,
            fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
            lineHeight = 12.sp,
        )
    }
}
