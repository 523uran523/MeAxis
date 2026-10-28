p = r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\app\root_shell.dart"
data = open(p, "r", encoding="utf-8").read()

old = """    _RootDestination(
      icon: CupertinoIcons.chart_bar,
      label: 'Отчёты',
      screen: ReportsScreen(),
    ),"""

# Note actual label text in file may be mojibake; instead replace the unique ASCII portion only.
old2 = "    _RootDestination(\n      icon: CupertinoIcons.chart_bar,\n      label:"
assert old2 in data, "marker not found"
insertion = """    _RootDestination(
      icon: CupertinoIcons.alarm,
      label: 'Фокус',
      screen: TodayScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.chart_bar,
      label:"""
data = data.replace(old2, insertion, 1)

# ensure import
if "features/focus/today/today_screen.dart" not in data:
    data = data.replace(
        "import '../features/onboarding/onboarding_sheet.dart';",
        "import '../features/onboarding/onboarding_sheet.dart';\nimport '../features/focus/today/today_screen.dart';",
        1,
    )

open(p, "w", encoding="utf-8").write(data)
print("done")
