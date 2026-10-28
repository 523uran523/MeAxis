p=r"C:\Users\523ur\Documents\MyProjects\MeAxis\lib\app\root_shell.dart"
data=open(p,"rb").read()
bad=b"    _RootDestination(\\n      icon: CupertinoIcons.alarm,\\n      label: '\xd4?????',\\n      screen: TodayScreen(),\\n    ),\\n    _RootDestination(\n      icon: CupertinoIcons.chart_bar,"
# Find simpler: locate substring b"TodayScreen(),\\n    ),\\n    _RootDestination(\n      icon: CupertinoIcons.chart_bar,"
old=b"TodayScreen(),\\n    ),\\n    _RootDestination(\n      icon: CupertinoIcons.chart_bar,"
repl=b"""TodayScreen(),
    ),
    _RootDestination(
      icon: CupertinoIcons.chart_bar,"""
assert old in data, "old not found"
data=data.replace(old,repl)
open(p,"wb").write(data)
print("done")
