from pathlib import Path
p = Path(r"C:\Users\523ur\Documents\MyProjects\MeAxis\pubspec.yaml")
s = p.read_text(encoding="utf-8")
s = s.replace("  home_widget: ^0.10.0", "  home_widget: ^0.10.0\n  workmanager: ^0.10.10\n  hors: ^0.9.2", 1)
p.write_text(s, encoding="utf-8")
print("ok")
