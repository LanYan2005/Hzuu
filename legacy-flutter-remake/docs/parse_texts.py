import re
from pathlib import Path

t = Path(r"D:\Agent_develop\Hzuu\docs\ui3.xml").read_text(encoding="utf-8", errors="ignore")
texts = re.findall(r'text="([^"]+)"', t)
print("\n".join(texts))
