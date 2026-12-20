from pathlib import Path

ROOT = Path(r"D:\Agent_develop\Hzuu\app\src\main\kotlin\com\hzuu\hzu_timetable\ui")

FILTER_SIG = """private fun FilterChip(
    label: String,
    selected: Boolean,
    outline: Color,
    ink: Color,
    onClick: () -> Unit,
)"""


def inject_after_signature(text: str, signature: str, inject: str = "    val c = campusPalette()\n") -> str:
    idx = text.find(signature)
    if idx < 0:
        raise SystemExit(f"signature not found: {signature[:80]!r}")
    brace = text.find("{", idx + len(signature) - 1)
    if brace < 0:
        raise SystemExit(f"brace not found for {signature[:60]!r}")
    insert_at = brace + 1
    after = text[insert_at : insert_at + 120]
    if "val c = campusPalette()" in after:
        return text
    return text[:insert_at] + "\n" + inject + text[insert_at:]


for name in ("CoursesScreen.kt", "EmptyRoomsScreen.kt"):
    p = ROOT / name
    t = inject_after_signature(p.read_text(encoding="utf-8"), FILTER_SIG)
    p.write_text(t, encoding="utf-8")
    print(f"{name} FilterChip")

p = ROOT / "ExamsScreen.kt"
t = inject_after_signature(p.read_text(encoding="utf-8"), "private fun NextExamHero(item: ExamItem, days: Long?)")
p.write_text(t, encoding="utf-8")
print("ExamsScreen NextExamHero")

p = ROOT / "GradesScreen.kt"
t = inject_after_signature(
    p.read_text(encoding="utf-8"),
    """private fun GradeCard(
    item: GradeItem,
    surface: Color,
    outline: Color,
    ink: Color,
    muted: Color,
)""",
)
p.write_text(t, encoding="utf-8")
print("GradesScreen GradeCard")

p = ROOT / "LoginScreen.kt"
t = p.read_text(encoding="utf-8")
old = """@Composable
private fun fieldColors(bg: Color, outline: Color) = OutlinedTextFieldDefaults.colors(
    focusedContainerColor = bg,
    unfocusedContainerColor = bg,
    disabledContainerColor = bg,
    focusedBorderColor = c.primary,
    unfocusedBorderColor = outline,
    disabledBorderColor = outline,
    cursorColor = c.primary,
    focusedLeadingIconColor = c.primary,
)"""
new = """@Composable
private fun fieldColors(bg: Color, outline: Color): androidx.compose.material3.TextFieldColors {
    val c = campusPalette()
    return OutlinedTextFieldDefaults.colors(
        focusedContainerColor = bg,
        unfocusedContainerColor = bg,
        disabledContainerColor = bg,
        focusedBorderColor = c.primary,
        unfocusedBorderColor = outline,
        disabledBorderColor = outline,
        cursorColor = c.primary,
        focusedLeadingIconColor = c.primary,
    )
}"""
if old not in t:
    raise SystemExit("Login fieldColors block missing")
p.write_text(t.replace(old, new), encoding="utf-8")
print("LoginScreen fieldColors")

p = ROOT / "TimetableScreen.kt"
t = p.read_text(encoding="utf-8")
t = t.replace("muted: Color = c.muted,", "muted: Color = LightCampusPalette.muted,")
if "import com.hzuu.hzu_timetable.ui.theme.LightCampusPalette" not in t:
    if "import com.hzuu.hzu_timetable.ui.theme.campusPalette" in t:
        t = t.replace(
            "import com.hzuu.hzu_timetable.ui.theme.campusPalette",
            "import com.hzuu.hzu_timetable.ui.theme.LightCampusPalette\n"
            "import com.hzuu.hzu_timetable.ui.theme.campusPalette",
        )
    else:
        t = t.replace(
            "import com.hzuu.hzu_timetable.ui.theme.CampusColors",
            "import com.hzuu.hzu_timetable.ui.theme.CampusColors\n"
            "import com.hzuu.hzu_timetable.ui.theme.LightCampusPalette\n"
            "import com.hzuu.hzu_timetable.ui.theme.campusPalette",
        )

t = inject_after_signature(
    t,
    """private fun SegmentTab(
    label: String,
    selected: Boolean,
    modifier: Modifier = Modifier,
    muted: Color = LightCampusPalette.muted,
    onClick: () -> Unit,
)""",
)
t = inject_after_signature(
    t,
    """private fun WeekPickerDialog(
    weekCount: Int,
    current: Int,
    reference: Int,
    ink: Color,
    muted: Color,
    outline: Color,
    surface: Color,
    surfaceLow: Color,
    onSelect: (Int) -> Unit,
    onDismiss: () -> Unit,
)""",
)
t = inject_after_signature(
    t,
    """private fun DetailCard(
    icon: ImageVector,
    label: String,
    value: String,
    surface: Color,
    ink: Color,
    muted: Color,
)""",
)
t = inject_after_signature(
    t,
    """private fun QingTongWeekGrid(
    week: TimetableWeek,
    periodCount: Int,
    dark: Boolean,
    ink: Color,
    muted: Color,
    outline: Color,
    onLessonClick: (Lesson, Int) -> Unit,
)""",
)
p.write_text(t, encoding="utf-8")
print("TimetableScreen helpers")
print("done")
