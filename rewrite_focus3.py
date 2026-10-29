import re, pathlib
src = pathlib.Path(r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\features\focus")
skip = {"today", "inbox"}
count = 0
for p in src.rglob("*.dart"):
    if any(part in skip for part in p.relative_to(src).parts):
        continue
    s = p.read_text(encoding="utf-8")
    s2 = re.sub(r"'../../(app|core|data|state)/", "'../../../\\1/", s)
    if s2 != s:
        count += 1
        p.write_text(s2, encoding="utf-8")
print("rewritten", count)
