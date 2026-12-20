import re
t = open(r'D:\Agent_develop\Hzuu\docs\ui.xml', encoding='utf-8', errors='ignore').read()
for m in re.finditer(r'<node[^/]*/>|<node[^>]*>', t):
    s = m.group(0)
    if any(k in s for k in ['登录', '账号', '密码', '记住', 'EditText', 'Button']):
        text = re.search(r'text="([^"]*)"', s)
        bounds = re.search(r'bounds="([^"]+)"', s)
        cls = re.search(r'class="([^"]+)"', s)
        print(
            (text.group(1) if text else ''),
            '|',
            bounds.group(1) if bounds else '',
            '|',
            (cls.group(1).split('.')[-1] if cls else ''),
        )
