from pathlib import Path

p = Path(
    r"D:/Agent_develop/Hzuu/app/src/main/kotlin/com/hzuu/hzu_timetable/data/auth/CampusAuthService.kt"
)
t = p.read_text(encoding="utf-8")
# Broken: Regex("\s+")  -> Fixed: Regex("\\s+")
bad = 'Regex("\\s+")'  # in Python this is Regex("\s+") one backslash in file... wait
# File currently contains: Regex("\s+") where \s is one backslash + s (invalid Kotlin)
# We want file to contain: Regex("\\s+") two backslashes + s

# Find the bad pattern by scanning
idx = t.find(".replace(Regex(")
print("snippet", repr(t[idx : idx + 40]))

# Replace the specific broken call near skip fallback
t2 = t.replace(
    '.replace(Regex("\\s+"), " ")',
    '.replace(Regex("\\\\s+"), " ")',
)
# If file already has one backslash represented as \s in a normal string read:
# When Python reads file with \s, it keeps backslash-s as two chars \ and s.
# So bad in Python string is: Regex("\s+")  written as 'Regex("\\s+")'
# good to write: 'Regex("\\\\s+")'

if t2 == t:
    # try chr form
    broken = '.replace(Regex("' + chr(92) + 's+"), " ")'
    fixed = '.replace(Regex("' + chr(92) + chr(92) + 's+"), " ")'
    print("broken exists", broken in t)
    t2 = t.replace(broken, fixed)
print("changed", t2 != t)
# verify
idx = t2.find(".replace(Regex(")
print("after", repr(t2[idx : idx + 45]))
p.write_text(t2, encoding="utf-8")
