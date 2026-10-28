p=r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\app\root_shell.dart"
s=open(p,encoding="utf-8").read()
needle="_RootDestination(\\n      icon: CupertinoIcons.alarm,\\n      label: 'Мнение',\\n      screen: TodayScreen(),\\n    ),\\n    _RootDestination(\n      icon: CupertinoIcons.chart_bar,"
needle2="_RootDestination(\\n      icon: CupertinoIcons.alarm,\\n      label: 'Фокус',\\n      screen: TodayScreen(),\\n    ),\\n    _RootDestination(\n      icon: CupertinoIcons.chart_bar,"
print("literal count:", s.count(needle))
# Replace constructed broken line
s=s.replace("_RootDestination(\\n      icon: CupertinoIcons.alarm,\\n      label: '?????',\\n      screen: TodayScreen(),\\n    ),\\n    _RootDestination(\n      icon: CupertinoIcons.chart_bar,",
"""    _RootDestination(
      icon: CupertinoIcons.alarm,
      label: 'Фокус',
      screen: TodayScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.chart_bar,""")
open(p,"w",encoding="utf-8").write(s)
print("done")
PY