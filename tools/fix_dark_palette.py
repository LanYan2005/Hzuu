from pathlib import Path

ROOT = Path(r"D:\Agent_develop\Hzuu\app\src\main\kotlin\com\hzuu\hzu_timetable")

COMMON_OLD = """    val dark = isSystemInDarkTheme()
    val paper = if (dark) CampusColors.backgroundDark else CampusColors.backgroundLight
    val surfaceLowest = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLowest
    val ink = if (dark) CampusColors.inkDark else CampusColors.inkLight
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant"""

COMMON_NEW = """    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant"""

TIMETABLE_OLD = """    val dark = isSystemInDarkTheme()
    val paper = if (dark) CampusColors.backgroundDark else CampusColors.backgroundLight
    val surfaceLowest = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLowest
    val surfaceLow = if (dark) CampusColors.surfaceContainer else CampusColors.surfaceLow
    val ink = if (dark) CampusColors.inkDark else CampusColors.inkLight
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant"""

TIMETABLE_NEW = """    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val surfaceLowest = c.surfaceLowest
    val surfaceLow = c.surfaceLow
    val ink = c.ink
    val muted = c.muted
    val outline = c.outlineVariant"""

LOGIN_OLD = """    val dark = isSystemInDarkTheme()
    val paper = if (dark) CampusColors.backgroundDark else CampusColors.backgroundLight
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight
    val ink = if (dark) CampusColors.inkDark else CampusColors.inkLight
    val fieldBg = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLow
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant"""

LOGIN_NEW = """    val c = campusPalette()
    val dark = c.isDark
    val paper = c.background
    val muted = c.muted
    val ink = c.ink
    val fieldBg = c.surfaceLow
    val outline = c.outlineVariant"""

SHELL_OLD = """    val dark = isSystemInDarkTheme()
    val barBg = if (dark) Color(0xFF1B1C1A) else CampusColors.surfaceLowest
    val outline = if (dark) CampusColors.lineDark else CampusColors.outlineVariant
    val muted = if (dark) CampusColors.mutedDark else CampusColors.mutedLight"""

SHELL_NEW = """    val c = campusPalette()
    val dark = c.isDark
    val barBg = c.surfaceLowest
    val outline = c.outlineVariant
    val muted = c.muted"""

replacements = {
    ROOT / "ui" / "HomeScreen.kt": [(COMMON_OLD, COMMON_NEW)],
    ROOT / "ui" / "TodayScreen.kt": [(COMMON_OLD, COMMON_NEW)],
    ROOT / "ui" / "CoursesScreen.kt": [(COMMON_OLD, COMMON_NEW)],
    ROOT / "ui" / "ExamsScreen.kt": [(COMMON_OLD, COMMON_NEW)],
    ROOT / "ui" / "GradesScreen.kt": [(COMMON_OLD, COMMON_NEW)],
    ROOT / "ui" / "EmptyRoomsScreen.kt": [(COMMON_OLD, COMMON_NEW)],
    ROOT / "ui" / "NoticesScreen.kt": [(COMMON_OLD, COMMON_NEW)],
    ROOT / "ui" / "TimetableScreen.kt": [(TIMETABLE_OLD, TIMETABLE_NEW)],
    ROOT / "ui" / "LoginScreen.kt": [(LOGIN_OLD, LOGIN_NEW)],
    ROOT / "ui" / "CampusShell.kt": [(SHELL_OLD, SHELL_NEW)],
}

TOKEN_SWAPS = [
    ("CampusColors.badgeBg", "c.badgeBg"),
    ("CampusColors.badgeFg", "c.badgeFg"),
    ("CampusColors.danger", "c.danger"),
    ("CampusColors.surfaceContainer", "c.surfaceContainer"),
    ("CampusColors.surfaceVariant", "c.surfaceVariant"),
    ("CampusColors.mutedLight", "c.muted"),
    ("CampusColors.brandFill", "c.primaryFill"),
]

PRIMARY_FILL_PATTERNS = [
    (".background(CampusColors.primary)", ".background(c.primaryFill)"),
    ("containerColor = CampusColors.primary", "containerColor = c.primaryFill"),
    ("checkedTrackColor = CampusColors.primary", "checkedTrackColor = c.primaryFill"),
    (
        "if (selected) CampusColors.primary else Color.Transparent",
        "if (selected) c.primaryFill else Color.Transparent",
    ),
    (
        "if (isToday) CampusColors.primary else Color.Transparent",
        "if (isToday) c.primaryFill else Color.Transparent",
    ),
    (
        "if (selected) CampusColors.primary else outline",
        "if (selected) c.primaryFill else outline",
    ),
    ("selected -> CampusColors.primary", "selected -> c.primaryFill"),
    ("active = CampusColors.primary", "active = c.primary"),
]


def ensure_import(text: str) -> str:
    if "campusPalette(" in text and "import com.hzuu.hzu_timetable.ui.theme.campusPalette" not in text:
        if "import com.hzuu.hzu_timetable.ui.theme.CampusColors" in text:
            text = text.replace(
                "import com.hzuu.hzu_timetable.ui.theme.CampusColors",
                "import com.hzuu.hzu_timetable.ui.theme.CampusColors\n"
                "import com.hzuu.hzu_timetable.ui.theme.campusPalette",
            )
        else:
            text = text.replace(
                "package com.hzuu.hzu_timetable.ui\n",
                "package com.hzuu.hzu_timetable.ui\n\n"
                "import com.hzuu.hzu_timetable.ui.theme.campusPalette\n",
            )
    return text


for path, pairs in replacements.items():
    text = path.read_text(encoding="utf-8")
    orig = text
    for old, new in pairs:
        if old not in text:
            print(f"MISSING BLOCK in {path.name}")
        else:
            text = text.replace(old, new)
    for a, b in PRIMARY_FILL_PATTERNS:
        text = text.replace(a, b)
    for a, b in TOKEN_SWAPS:
        text = text.replace(a, b)
    text = text.replace("CampusColors.primary", "c.primary")
    text = ensure_import(text)
    if text != orig:
        path.write_text(text, encoding="utf-8")
        print(f"updated {path.name}")
    else:
        print(f"no change {path.name}")

main = ROOT / "MainActivity.kt"
t = main.read_text(encoding="utf-8")
t2 = t.replace(
    "import com.hzuu.hzu_timetable.ui.theme.CampusColors",
    "import com.hzuu.hzu_timetable.ui.theme.campusPalette",
).replace(
    "CircularProgressIndicator(color = CampusColors.brandFill)",
    "CircularProgressIndicator(color = campusPalette().primaryFill)",
)
main.write_text(t2, encoding="utf-8")
print("updated MainActivity.kt")
